import DootCore
import Foundation
import Observation
import SwiftData
import AppKit

/// The main window's model: `ListState` (DootCore) adapted to SwiftData and
/// the window's `UndoManager`. The menu bar, the list's keys, the toolbar
/// and drive mode all call these same methods. What each command does is
/// `ListState`'s; here its effect is written to the store and its undo step
/// registered.
///
/// Undo is registered here, not by SwiftData (`isUndoEnabled`), so each
/// action has a name ("Undo Delete Task") and undo can select what it restored.
@Observable
final class ListModel {
    let context: ModelContext
    /// The window's undo manager, set by the view.
    @ObservationIgnored var undoManager: UndoManager?
    /// Injectable clock and calendar: snapshots and drive pin "today" to
    /// Thursday 10 December 2026 and the week to Monday.
    @ObservationIgnored var now: () -> Date = { .now }
    private(set) var state = ListState(today: .now, calendar: .autoupdatingCurrent)
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    var calendar: Calendar {
        get { state.calendar }
        set { state.calendar = newValue }
    }
    /// The view in the sidebar.
    var view: ViewKind { state.view }
    var selection: Set<UUID> {
        get { state.selection }
        set { state.selection = newValue }
    }
    /// The row open as a card, if any; its title field edits `draft`.
    var editingID: UUID? { state.editingID }
    var draft: String {
        get { state.editor?.text ?? "" }
        set { state.setDraft(newValue) }
    }
    /// The row (or open card) the date popover hangs from, if it is open.
    var datePopoverID: UUID? {
        get { state.datePopoverID }
        set { state.datePopoverID = newValue }
    }
    /// The day the lists are drawn for (see `ListState.today`).
    var today: Date { state.today }

    init(context: ModelContext) {
        self.context = context
        // Midnight, a clock change, a time zone change. The system posts the
        // day change on wake too when the day moved while asleep; coming back
        // to the app is a second chance.
        for name in [Notification.Name.NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange,
                     NSApplication.didBecomeActiveNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.dayChanged() }
            })
        }
    }

    /// Re-reads the clock. Also called after `now` is replaced (snapshots, drive).
    func dayChanged() {
        state.dayChanged(now: now(), records())
    }

    // MARK: Reading

    func allItems() -> [TodoItem] {
        (try? context.fetch(FetchDescriptor<TodoItem>())) ?? []
    }

    private func records() -> [TaskRecord] { allItems().map(\.record) }

    /// The start of the task's due day in the current calendar.
    func due(_ t: TodoItem) -> Date? {
        t.due?.start(in: calendar)
    }

    /// The sections of a view, with their tasks, top to bottom.
    func sections(_ kind: ViewKind? = nil, from items: [TodoItem]) -> [(section: ListSection, items: [TodoItem])] {
        let byID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return state.sections(items.map(\.record), view: kind).map { ($0, $0.ids.compactMap { byID[$0] }) }
    }

    /// The current view's rows in display order.
    func rows(from items: [TodoItem]) -> [TodoItem] {
        sections(from: items).flatMap(\.items)
    }

    func rows() -> [TodoItem] { rows(from: allItems()) }

    func count(_ kind: ViewKind, from items: [TodoItem]) -> Int? {
        state.count(kind, items.map(\.record))
    }

    var hasOverdue: Bool { state.hasOverdue(records()) }

    // MARK: Views

    /// Bumped by the menu's view commands: focus goes to the list (a change
    /// made in the sidebar leaves focus in the sidebar).
    private(set) var listFocusRequest = 0

    /// ⌘1–⌘4, ⌘} and ⌘{: show the view and put focus in its list.
    func showFromMenu(_ kind: ViewKind) {
        show(kind)
        listFocusRequest += 1
    }

    func show(_ kind: ViewKind) { apply(state.show(kind, records())) }

    // MARK: Commands (each is ListState's; see there)

    func newTask() { apply(state.newTask(now: now(), records())) }

    func capture(_ title: String, due: CalendarDay? = nil) {
        apply(ListEffect(changes: [ListState.capture(title, due: due, now: now())]))
    }

    func openTask(_ id: UUID? = nil) { apply(state.openTask(id, records())) }
    /// `follow` (Return, ⌘↩): a new task whose typed date moved it out of
    /// this view is shown in its view.
    func closeEditor(follow: Bool = false) { apply(state.closeEditor(records(), follow: follow)) }
    func removeDraftDate() { state.removeDraftDate() }
    func pasteIntoDraft(before: String, after: String) { state.pasteIntoDraft(before: before, after: after) }
    func cancelEditor() { apply(state.cancelEditor(records())) }
    func toggleDone(_ ids: Set<UUID>? = nil) { apply(state.toggleDone(ids, now: now(), records())) }
    func toggleInProgress(_ ids: Set<UUID>? = nil) { apply(state.toggleInProgress(ids, now: now(), records())) }
    func setStatus(_ new: Status, _ ids: Set<UUID>? = nil) { apply(state.setStatus(new, ids, now: now(), records())) }

    /// ⌘T, ⇧⌘T, ⇧⌘I. Stored as the calendar day.
    func setDue(_ date: Date?, _ ids: Set<UUID>? = nil) { apply(state.setDue(day(date), ids, records())) }
    func dueToday() { setDue(today) }
    func dueTomorrow() { setDue(ViewRules.tomorrow(now: today, calendar: calendar)) }
    func rescheduleOverdue() { apply(state.rescheduleOverdue(records())) }
    func openDatePopover(_ id: UUID? = nil) { state.openDatePopover(id, records()) }
    func pickDate(_ date: Date?) { apply(state.pickDate(day(date), records())) }
    func deleteSelection() { apply(state.deleteSelection(records())) }
    func moveSelection(by delta: Int) { state.moveSelection(by: delta, records()) }
    func ensureSelection(in order: [UUID]) { state.ensureSelection(in: order) }

    private func day(_ date: Date?) -> CalendarDay? { date.map { CalendarDay($0, calendar: calendar) } }

    // MARK: The adapter

    /// Writes the effect's changes, registers its undo step, and opens a
    /// reopened card on the next turn (opened inside the undo, the card's
    /// title never took the keys: the list kept them).
    private func apply(_ effect: ListEffect) {
        if !effect.changes.isEmpty {
            var byID = Dictionary(allItems().map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            for change in effect.changes {
                switch change {
                case .insert(let r):
                    let item = TodoItem(r)
                    context.insert(item)
                    byID[r.id] = item
                case .update(let r):
                    byID[r.id]?.apply(r)
                case .delete(let id):
                    if let item = byID.removeValue(forKey: id) { context.delete(item) }
                }
            }
            save()
        }
        if let step = effect.undo { register(step) }
        if let editor = effect.reopen {
            DispatchQueue.main.async { self.state.reopen(editor) }
        }
    }

    /// One registration per command, so the step's name is the action name.
    /// Undoing it performs the step, which registers the inverse (redo).
    private func register(_ step: UndoStep) {
        guard let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.apply(model.state.perform(step, model.records())) }
        }
        undoManager.setActionName(step.name)
    }

    private func save() {
        do { try context.save() } catch { print("Doot: save failed: \(error)") }
    }
}
