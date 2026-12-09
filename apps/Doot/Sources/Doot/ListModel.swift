import DootCore
import Foundation
import Observation
import SwiftData
import AppKit

/// The main window's state and every task command. The menu bar, the list's
/// keys, the toolbar and drive mode all call these same methods.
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
    @ObservationIgnored var calendar = Calendar.autoupdatingCurrent

    /// The view in the sidebar. The app opens on Today (RESEARCH Part 2, 3).
    private(set) var view: ViewKind = .today
    var selection: Set<UUID> = []
    /// The row last selected in each view, restored on coming back.
    @ObservationIgnored private var lastSelection: [ViewKind: Set<UUID>] = [:]
    /// The row open as a card, if any. Its draft title lives in `draft`.
    private(set) var editingID: UUID?
    var draft = ""
    /// A task made by ⌘N that has not been closed yet: discarded if left empty.
    private var editingIsNew = false
    /// The row (or open card) the date popover hangs from, if it is open.
    var datePopoverID: UUID?
    /// The moment the lists are drawn for: which day is "today" for every
    /// view rule, the presets and ⌘T. Read from `now` at launch and again
    /// when the day changes, so Done rows leave and "today" moves at midnight.
    /// Timestamps (created, completed) read `now` itself.
    private(set) var today = Date.now
    /// Tasks marked Done from In progress today: they keep their place in
    /// Today's In progress section until the day changes (PLAN 3.4).
    private(set) var markedDoneFromInProgress: Set<UUID> = []
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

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
        let new = now()
        guard !calendar.isDate(new, inSameDayAs: today) else { return }
        today = new
        markedDoneFromInProgress = []
        ensureSelection(in: rows().map(\.id))
    }

    // MARK: Reading

    private func info(_ t: TodoItem) -> TaskInfo {
        TaskInfo(id: t.id, status: t.status, due: due(t), createdAt: t.createdAt, completedAt: t.completedAt)
    }

    /// The start of the task's due day in the current calendar: the due day is
    /// stored as a calendar day and becomes a `Date` only here, for the rules.
    func due(_ t: TodoItem) -> Date? {
        t.due?.start(in: calendar)
    }

    /// The sections of a view, with their tasks, top to bottom.
    func sections(_ kind: ViewKind? = nil, from items: [TodoItem]) -> [(section: ListSection, items: [TodoItem])] {
        let byID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return ViewRules.sections(kind ?? view, tasks: items.map(info), markedDoneFromInProgress: markedDoneFromInProgress,
                                  now: today, calendar: calendar)
            .map { ($0, $0.ids.compactMap { byID[$0] }) }
    }

    /// The current view's rows in display order.
    func rows(from items: [TodoItem]) -> [TodoItem] {
        sections(from: items).flatMap(\.items)
    }

    func allItems() -> [TodoItem] {
        (try? context.fetch(FetchDescriptor<TodoItem>())) ?? []
    }

    func rows() -> [TodoItem] { rows(from: allItems()) }

    func count(_ kind: ViewKind, from items: [TodoItem]) -> Int? {
        return ViewRules.count(kind, tasks: items.map(info), now: today, calendar: calendar)
    }

    var hasOverdue: Bool {
        allItems().contains { ViewRules.isOverdue(info($0), now: today, calendar: calendar) }
    }

    // MARK: Views

    /// Bumped by the menu's view commands: focus goes to the list (a change
    /// made in the sidebar leaves focus in the sidebar).
    private(set) var listFocusRequest = 0

    /// ⌘1–⌘7, ⌘} and ⌘{: show the view and put focus in its list.
    func showFromMenu(_ kind: ViewKind) {
        show(kind)
        listFocusRequest += 1
    }

    /// ⌘1–⌘7, ⌘} and ⌘{, the sidebar. Selection comes back to the row last
    /// selected in that view if it is still there, else the first row.
    func show(_ kind: ViewKind) {
        guard kind != view else { return }
        closeEditor()
        datePopoverID = nil
        lastSelection[view] = selection
        view = kind
        selection = ListRules.ensureSelection(lastSelection[kind] ?? [], in: rows().map(\.id))
    }

    // MARK: Commands

    /// ⌘N, the toolbar +, and "+ New task": add a row dated to stay in this
    /// view (PLAN 3.4) and open it. In Done it adds to the Inbox.
    func newTask() {
        closeEditor()
        datePopoverID = nil
        if view == .done { show(.inbox) }
        let due = ViewRules.newTaskDue(view, now: today, calendar: calendar).map { CalendarDay($0, calendar: calendar) }
        let item = TodoItem(title: "", due: due, createdAt: now())
        context.insert(item)
        save()
        selection = [item.id]
        editingID = item.id
        editingIsNew = true
        draft = ""
    }

    /// The capture panel's save. Undated, it lands in the Inbox (PLAN 3.4);
    /// with a date phrase, in the views of its day. No undo step and no selection change: the capture happens
    /// in another app, and the main window stays as it was (RESEARCH Part 2,
    /// 3 and 7). Delete the task to take it back.
    func capture(_ title: String, due: CalendarDay? = nil) {
        context.insert(TodoItem(title: title, due: due, createdAt: now()))
        save()
    }

    /// Return or double-click on a row: open it as a card.
    func openTask(_ id: UUID? = nil) {
        guard let id = id ?? rows().first(where: { selection.contains($0.id) })?.id,
              let item = item(id) else { return }
        closeEditor()
        selection = [id]
        editingID = id
        editingIsNew = false
        draft = item.title
    }

    /// Return, ⌘↩ or focus leaving the field: keep the title (Esc is
    /// `cancelEditor`). An empty
    /// new task is discarded; an emptied existing title is left as it was.
    func closeEditor() {
        guard let id = editingID else { return }
        editingID = nil
        guard let item = item(id) else { return }
        let title = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if editingIsNew {
            if title.isEmpty {
                let order = rows().map(\.id)
                context.delete(item)
                selection = ListRules.selection(afterRemoving: [id], from: order).map { [$0] } ?? []
            } else {
                item.title = title
                registerUndo("New Task") { $0.delete([id], name: "New Task") }
            }
        } else if !title.isEmpty, title != item.title {
            let old = TodoFields(item)
            item.title = title
            registerUndo("Edit Title") { $0.replace([old], name: "Edit Title") }
        }
        editingIsNew = false
        save()
    }

    /// Esc in the card (decided 2026-12-10, no confirmation; undo instead).
    /// A new task is discarded; if it had text, ⌘Z ("Undo Discard New Task")
    /// brings it back open with the text. An existing title goes back to what
    /// it was when the card opened; if it had changed, ⌘Z ("Undo Revert
    /// Title") puts the typed title in. With nothing typed it just closes.
    func cancelEditor() {
        guard let id = editingID, let item = item(id) else { return closeEditor() }
        let typed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if editingIsNew {
            var fields = TodoFields(item)
            fields.title = typed
            draft = ""
            closeEditor()
            if !typed.isEmpty { registerUndo("Discard New Task") { $0.restoreNew(fields) } }
        } else {
            draft = item.title
            closeEditor()
            guard !typed.isEmpty, typed != item.title else { return }
            var fields = TodoFields(item)
            fields.title = typed
            registerUndo("Revert Title") { $0.replace([fields], name: "Revert Title") }
        }
    }

    /// Undo of a discarded new task: back, open with its text, still new (so
    /// Esc discards it again and Return saves it as "New Task").
    private func restoreNew(_ fields: TodoFields) {
        closeEditor()
        var stored = fields
        stored.title = ""
        context.insert(stored.makeItem())
        save()
        reveal([fields.id])
        selection = [fields.id]
        // Opened on the next turn: opened inside the undo, the card's title
        // never took the keys (the list kept them).
        DispatchQueue.main.async {
            self.editingID = fields.id
            self.editingIsNew = true
            self.draft = fields.title
        }
        registerUndo("Discard New Task") { model in
            model.draft = ""
            model.closeEditor()
            model.registerUndo("Discard New Task") { $0.restoreNew(fields) }
        }
    }

    /// Space, ⌘K and the status circle: Done ↔ Todo for the whole selection.
    /// With a card open it marks the open task and leaves the card open, so
    /// the title commits later as an undo step of its own.
    func toggleDone(_ ids: Set<UUID>? = nil) {
        let items = targets(ids)
        // Done → back: a task marked Done from In progress today goes back to
        // In progress, so Space twice leaves it as it was.
        setStatus(Status.toggledDone(items.map(\.status)), ids, restoreInProgress: true)
    }

    /// P and ⇧⌘K: In progress ↔ Todo.
    func toggleInProgress(_ ids: Set<UUID>? = nil) {
        setStatus(Status.toggledInProgress(targets(ids).map(\.status)), ids)
    }

    /// ⌥⌘K, the right-click menu, the status chip.
    func setStatus(_ new: Status, _ ids: Set<UUID>? = nil, restoreInProgress: Bool = false) {
        let items = targets(ids).filter { $0.status != new }
        guard !items.isEmpty else { return }
        let name = switch new {
        case .done: "Mark as Done"
        case .inProgress: "Mark as In Progress"
        case .todo: "Mark as Todo"
        }
        change(items, name: name) {
            if new == .done, $0.status == .inProgress { self.markedDoneFromInProgress.insert($0.id) }
            let back = restoreInProgress && new == .todo && self.markedDoneFromInProgress.contains($0.id)
            if new != .done { self.markedDoneFromInProgress.remove($0.id) }
            $0.setStatus(back ? .inProgress : new, now: self.now())
        }
    }

    /// ⌘T, ⇧⌘T, ⇧⌘I, the date popover. Stored as the calendar day.
    func setDue(_ date: Date?, _ ids: Set<UUID>? = nil) {
        let day = date.map { CalendarDay($0, calendar: calendar) }
        let items = targets(ids).filter { $0.due != day }
        guard !items.isEmpty else { return }
        change(items, name: day == nil ? "Clear Date" : "Set Date") { $0.due = day }
    }

    func dueToday() { setDue(today) }
    func dueTomorrow() { setDue(ViewRules.interval(.today, now: today, calendar: calendar)!.end) }

    /// ⇧⌘R and the Overdue header's Reschedule: every overdue task to today, one undo step.
    func rescheduleOverdue() {
        let items = allItems().filter { ViewRules.isOverdue(info($0), now: today, calendar: calendar) }
        guard !items.isEmpty else { return }
        let day = CalendarDay(today, calendar: calendar)
        change(items, name: "Reschedule Overdue") { $0.due = day }
    }

    /// ⇧⌘D, D, the date chip, the due text: open the date popover on the
    /// open card, else on the first selected row.
    func openDatePopover(_ id: UUID? = nil) {
        if let id, editingID != id { selection = [id] }
        datePopoverID = id ?? editingID ?? rows().first { selection.contains($0.id) }?.id
    }

    /// A preset, a picked day or Return in the popover: set the date and close it.
    func pickDate(_ date: Date?) {
        let ids: Set<UUID>? = editingID == nil ? nil : [editingID!]
        datePopoverID = nil
        setDue(date, ids)
    }

    /// ⌫ on the list, ⌘⌫ anywhere, Edit > Delete. No confirmation; undo instead.
    func deleteSelection() {
        // The new task being written is discarded, with no undo step.
        if editingIsNew, let id = editingID, selection == [id] {
            draft = ""
            closeEditor()
            return
        }
        // Anything else (the context menu, VoiceOver) deletes what was asked for.
        let requested = selection
        closeEditor()
        selection = requested
        let order = rows().map(\.id)
        let ids = selection.intersection(order)
        guard !ids.isEmpty else { return }
        delete(ids, name: ids.count == 1 ? "Delete Task" : "Delete \(ids.count) Tasks")
    }

    /// J / K.
    func moveSelection(by delta: Int) {
        if let id = ListRules.move(selection, in: rows().map(\.id), by: delta) { selection = [id] }
    }

    /// The list always has a selection when it has rows.
    func ensureSelection(in order: [UUID]) {
        let kept = ListRules.ensureSelection(selection, in: order)
        if kept != selection { selection = kept }
    }

    /// The tasks a command acts on: `ids`, else the open card, else the
    /// selected rows that are in this view (never a task off screen).
    private func targets(_ ids: Set<UUID>?) -> [TodoItem] {
        if let wanted = ids ?? editingID.map({ [$0] }) {
            return allItems().filter { wanted.contains($0.id) }
        }
        return rows().filter { selection.contains($0.id) }
    }

    /// One undoable change to some tasks. A row that leaves the view hands the
    /// selection to its neighbour (RESEARCH Part 2, 3); an open card whose
    /// row leaves is closed first.
    private func change(_ items: [TodoItem], name: String, _ apply: (TodoItem) -> Void) {
        let order = rows().map(\.id)
        let old = items.map(TodoFields.init)
        items.forEach(apply)
        save()
        registerUndo(name) { $0.replace(old, name: name) }
        let visible = Set(rows().map(\.id))
        if let id = editingID, !visible.contains(id) {
            // The title commits in this step too; the step keeps this name.
            closeEditor()
            undoManager?.setActionName(name)
        }
        if !selection.isEmpty, selection.isDisjoint(with: visible) {
            selection = ListRules.selection(afterRemoving: selection, from: order).map { [$0] } ?? []
        }
    }

    // MARK: Undoable primitives (each registers its own inverse)

    private func delete(_ ids: Set<UUID>, name: String) {
        let order = rows().map(\.id)
        let gone = ids.compactMap(item)
        let fields = gone.map(TodoFields.init)
        gone.forEach(context.delete)
        save()
        // Only when the selection lost rows: undo in another view leaves it be.
        if !selection.isDisjoint(with: ids) {
            selection = ListRules.selection(afterRemoving: ids, from: order).map { [$0] } ?? []
        }
        registerUndo(name) { $0.insert(fields, name: name) }
    }

    private func insert(_ fields: [TodoFields], name: String) {
        fields.forEach { context.insert($0.makeItem()) }
        save()
        let ids = Set(fields.map(\.id))
        reveal(ids)
        registerUndo(name) { $0.delete(ids, name: name) }
    }

    private func replace(_ fields: [TodoFields], name: String) {
        let pairs = fields.compactMap { f in item(f.id).map { (f, $0) } }
        let current = pairs.map { TodoFields($0.1) }
        pairs.forEach { $0.0.apply(to: $0.1) }
        save()
        reveal(Set(pairs.map(\.0.id)))
        registerUndo(name) { $0.replace(current, name: name) }
    }

    /// Undo and redo select what they restored or changed. When none of it is
    /// in this view, switch to the first view that shows it (RESEARCH Part 3,
    /// 11), so the result is on screen; a task in no view (due beyond next
    /// month) leaves the view and selection as they are.
    private func reveal(_ ids: Set<UUID>) {
        var visible = ids.intersection(rows().map(\.id))
        if visible.isEmpty, let kind = ViewRules.view(
            showing: ids, tasks: allItems().map(info), markedDoneFromInProgress: markedDoneFromInProgress,
            now: today, calendar: calendar) {
            show(kind)
            visible = ids.intersection(rows().map(\.id))
        }
        if !visible.isEmpty { selection = visible }
    }

    // MARK: Helpers

    private func item(_ id: UUID) -> TodoItem? {
        try? context.fetch(FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })).first
    }

    private func registerUndo(_ name: String, _ action: @escaping @MainActor (ListModel) -> Void) {
        guard let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { action(model) }
        }
        undoManager.setActionName(name)
    }

    private func save() {
        do { try context.save() } catch { print("Doot: save failed: \(error)") }
    }
}
