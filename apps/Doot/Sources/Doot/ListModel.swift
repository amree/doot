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
        set {
            state.fetchLinkTitles = Links.fetchEnabled
            Links.start(state.setDraft(newValue), then: linkFetched)
            announceDraft()
        }
    }
    /// The open card's note.
    var note: String {
        get { state.editor?.note ?? "" }
        set { state.setNote(newValue) }
    }
    func setNoteFocused(_ focused: Bool) { state.setNoteFocused(focused) }

    /// What a new task's draft asks VoiceOver to say ("Deadline set to
    /// Friday 11 December", "Added: …"), as the capture panel does (M5 left
    /// the card silent).
    private func announceDraft() {
        guard let text = state.editor?.draft?.announcement else { return }
        Self.announce(text)
        state.draftAnnounced()
    }

    /// A VoiceOver announcement, high priority.
    static func announce(_ text: String) {
        NSAccessibility.post(element: NSApp.mainWindow ?? NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
    /// The toolbar search field's text (ListState's search).
    var query: String {
        get { state.query }
        set { apply(state.setQuery(newValue, records())) }
    }
    var isSearching: Bool { state.isSearching }
    /// Bumped by ⌘F: focus goes to the search field.
    private(set) var searchFocusRequest = 0

    /// ⌘F: closes the card (changes kept), then focus to the field.
    func beginSearch() {
        apply(state.beginSearch(records()))
        searchFocusRequest += 1
    }

    /// Esc in the field or the results: the view and row from before, focus
    /// in the list.
    func endSearch() {
        apply(state.endSearch(records()))
        listFocusRequest += 1
    }

    /// The row (or open card) the date popover hangs from, if it is open.
    var datePopoverID: UUID? {
        get { state.datePopoverID }
        set { state.datePopoverID = newValue }
    }
    /// The row (or open card) the link popover hangs from, if it is open.
    var linkPopoverID: UUID? {
        get { state.linkPopoverID }
        set { state.linkPopoverID = newValue }
    }
    /// Whichever popover is open (date, link or status), by its row.
    var popoverID: UUID? { state.popoverID }
    /// A popover closed by a click outside it.
    func closePopovers() { (state.datePopoverID, state.linkPopoverID, state.statusPopoverID) = (nil, nil, nil) }
    /// The row (or open card) the status popover hangs from, if it is open.
    var statusPopoverID: UUID? {
        get { state.statusPopoverID }
        set { state.statusPopoverID = newValue }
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
                MainActor.assumeIsolated {
                    self?.dayChanged()
                    if name == .NSCalendarDayChanged { self?.purgeIfNewDay() }
                }
            })
        }
    }

    /// Re-reads the clock. Also called after `now` is replaced (snapshots, drive).
    func dayChanged() {
        apply(state.dayChanged(now: now(), records()))
    }

    /// At launch and on the system's day change only (never a clock or time
    /// zone change or coming back to the app): purges what has been in
    /// Recently Deleted for 30 days, once per calendar day later than the
    /// last purge (`RecentlyDeleted.purgeDue`), skipping tasks an undo step
    /// still names, so the undo history is never cleared by it.
    func purgeIfNewDay() {
        let today = CalendarDay(now(), calendar: calendar)
        guard RecentlyDeleted.purgeDue(lastPurge: lastPurgeDay, today: today) else { return }
        lastPurgeDay = today
        apply(state.purge(now: now(), keeping: undoIDs, records()))
    }

    /// Where the last purge's day is kept: the app's defaults; nil keeps it
    /// in memory (drive, so a pinned clock never leaves a day behind).
    @ObservationIgnored var purgeDayDefaults: UserDefaults? = .standard
    @ObservationIgnored private var memoryPurgeDay: CalendarDay?
    private static let purgeDayKey = "lastPurgeDay"
    private var lastPurgeDay: CalendarDay? {
        get { purgeDayDefaults.map { CalendarDay(rawValue: $0.integer(forKey: Self.purgeDayKey)) } ?? memoryPurgeDay }
        set {
            if let d = purgeDayDefaults { d.set(newValue?.rawValue, forKey: Self.purgeDayKey) } else { memoryPurgeDay = newValue }
        }
    }

    /// Every task a registered undo or redo step names (since launch or the
    /// last clear): the purge leaves them for a later day.
    @ObservationIgnored private var undoIDs: Set<UUID> = []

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
    /// What the menus enable (ListState's rule, on the store's tasks).
    var menuState: MenuState { state.menuState(records()) }

    // MARK: Views

    /// Bumped by the menu's view commands: focus goes to the list (a change
    /// made in the sidebar leaves focus in the sidebar).
    private(set) var listFocusRequest = 0

    /// ⌘1–⌘7, ⌘} and ⌘{: show the view and put focus in its list.
    func showFromMenu(_ kind: ViewKind) {
        show(kind)
        listFocusRequest += 1
    }

    func show(_ kind: ViewKind) { apply(state.show(kind, records())) }

    // MARK: Commands (each is ListState's; see there)

    func newTask() { apply(state.newTask(now: now(), records())) }
    /// ⇧Return in a new task's card: the draft's own ⇧Return decision.
    func addAnother() {
        let before = state.editingID
        apply(state.addAnother(now: now(), records()))
        if state.editingID == before { NSSound.beep() }
        announceDraft()
    }

    /// The capture panel's save. `pending`: the link's title fetch still
    /// under way, which may rename this task when it ends.
    func capture(_ title: String, due: CalendarDay? = nil, url: URL? = nil, note: String = "", status: Status = .todo,
                 pending: CaptureDraft.FetchRequest? = nil) {
        let change = ListState.capture(title, due: due, url: url, note: note, status: status, now: now())
        apply(ListEffect(changes: [change]))
        if case .insert(let record) = change { state.awaitTitle(pending, for: record) }
    }

    /// A link fetch came back: the open card's draft, else a saved task.
    func linkFetched(_ request: CaptureDraft.FetchRequest, _ result: LinkFetch?) {
        apply(state.linkFetched(request, result, records()))
    }

    /// ⌘O, Open Link, O on the list, a click on the host: the open card's
    /// link, else the selected rows' (or `id`'s).
    func openLinks(_ id: UUID? = nil) {
        let all = records()
        // A deleted task's link stays shut until it is recovered (read only).
        Links.open(id.map { id in all.filter { $0.id == id && !$0.isDeleted }.compactMap(\.url) } ?? state.links(all))
    }

    func openTask(_ id: UUID? = nil) { apply(state.openTask(id, records())) }
    /// this view is shown in its view.
    func closeEditor() { apply(state.closeEditor(records())) }
    func removeDraftDate() { state.removeDraftDate(); announceDraft() }
    func removeDraftLink() { state.removeDraftLink() }
    func removeDraftChip() { state.removeDraftChip() }
    func dismissAdded() { state.dismissAdded() }
    func pasteIntoDraft(before: String, after: String, clipboardTitle: String?) {
        state.fetchLinkTitles = Links.fetchEnabled
        Links.start(state.pasteIntoDraft(before: before, after: after, clipboardTitle: clipboardTitle), then: linkFetched)
        announceDraft()
    }
    func cancelEditor() { apply(state.cancelEditor(records())) }
    func toggleDone(_ ids: Set<UUID>? = nil) { apply(state.toggleDone(ids, now: now(), records())) }
    func toggleInProgress(_ ids: Set<UUID>? = nil) { apply(state.toggleInProgress(ids, now: now(), records())) }
    func setStatus(_ new: Status, _ ids: Set<UUID>? = nil) { apply(state.setStatus(new, ids, now: now(), records())) }

    /// ⇧⌘T, ⇧⌘D, the date popover. Stored as the calendar day.
    func setDue(_ date: Date?, _ ids: Set<UUID>? = nil) { apply(state.setDue(day(date), ids, records())) }
    /// ⌘T, bare T, Task > Plan for Today: a toggle (`ListState.togglePlanToday`).
    func togglePlanToday(_ ids: Set<UUID>? = nil) { apply(state.togglePlanToday(ids, records())) }
    /// The counts beside the section headers in Today (`ListState.headerCount`),
    /// the store read once per draw.
    func headerCounts(_ sections: [ListSection]) -> [ListSection.Kind: Int] {
        let all = records()
        return Dictionary(sections.compactMap { s in state.headerCount(s, all).map { (s.kind, $0) } }, uniquingKeysWith: { a, _ in a })
    }
    /// Plan for Today's title and whether it acts, for these rows (the context menu).
    func planTitle(_ ids: Set<UUID>) -> String { state.planTitle(ids, records()) }
    func canPlan(_ ids: Set<UUID>) -> Bool { state.canPlan(ids, records()) }
    /// Planned for today (or a day gone by): its row says "Planned".
    func isPlanned(_ t: TodoItem) -> Bool { state.isPlanned(t.record) }
    func dueTomorrow() { setDue(ViewRules.tomorrow(now: today, calendar: calendar)) }
    func rescheduleOverdue() { apply(state.rescheduleOverdue(records())) }
    func openDatePopover(_ id: UUID? = nil) { apply(state.openDatePopover(id, records())) }
    func pickDate(_ date: Date?) { apply(state.pickDate(day(date), records())) }
    /// S, ⇧⌘S Status…, the card's status chip.
    func openStatusPopover(_ id: UUID? = nil) { apply(state.openStatusPopover(id, records())) }
    /// 1, 2, 3, Return or a click in the status popover.
    func pickStatus(_ status: Status) { apply(state.pickStatus(status, now: now(), records())) }
    /// The statuses the status popover acts on (its starting row).
    var statusTargets: [Status] { state.statusTargets(records()) }

    /// The last press inside an open card (`CardClicks`): the focus check
    /// does not take it for leaving the card.
    @ObservationIgnored var lastCardClick: (id: UUID, at: Date)?

    /// The task list has the keys (set by the window's focus).
    @ObservationIgnored var listHasFocus = false

    /// Edit > Copy copies rows only in the main window, with its list
    /// focused, no popover and no sheet; anywhere else (a field, Settings,
    /// the ⌘/ window, a popover) it is the system's copy.
    var copyRowsHere: Bool {
        NSApp.keyWindow?.identifier?.rawValue.hasPrefix("main") == true && listHasFocus
            && !(NSApp.keyWindow?.firstResponder is NSText) && !state.popoverOpen && state.pending == nil
    }

    /// ⌘C on the list, ⌥⌘C Copy Link: plain text on the general pasteboard.
    func copyRows() { Self.copy(state.copyText(records())) }
    func copyLinks() { Self.copy(state.copyLinkText(records())) }
    private static func copy(_ text: String?) {
        guard let text else { return NSSound.beep() }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    /// The list's bare keys and the G prefix (`ListKeys`).
    @ObservationIgnored var keys = ListKeys()

    /// ⌘L, Edit Link…, the link chip, a row's host label.
    func openLinkPopover(_ id: UUID? = nil) { apply(state.openLinkPopover(id, records())) }
    /// The link popover's save: link, and title for "Use title", one step.
    func setLink(_ url: URL?, title: String? = nil) { apply(state.setLink(url, title: title, records())) }
    /// The link popover on a ⌘N card: the draft's link pill (paste rule for the title).
    func setDraftLink(_ url: URL?) {
        state.fetchLinkTitles = Links.fetchEnabled
        Links.start(state.setDraftLink(url), then: linkFetched)
    }
    func deleteSelection() { apply(state.deleteSelection(now: now(), records())) }
    /// The rows a drag from this window carries (set as it starts): the
    /// drops read them at once, with no pasteboard round trip.
    @ObservationIgnored var draggingIDs: Set<UUID> = []
    /// Where a reordering drag will land (the line above or below a row).
    /// Here, not in the list's state, so a drop on the sidebar, a new drag
    /// and the next click clear it (a cancelled drag sends no drop).
    var dropLine: DropLine?
    /// The sidebar row a drag is over that will take it (lit up); cleared
    /// when the drag ends, as AppKit sends no exit then.
    var dropTarget: ViewKind?

    /// A drag within a section (List's move), and ⌥⌘↑ ⌥⌘↓ (`ListState.reorder`, `shift`).
    func reorder(_ kind: ListSection.Kind, from: IndexSet, to: Int) { apply(state.reorder(kind, from: from, to: to, records())) }
    func shift(by delta: Int) { apply(state.shift(by: delta, records())) }
    /// Dry runs for the drop targets.
    func wouldReorder(_ kind: ListSection.Kind, from: IndexSet, to: Int) -> Bool {
        state.wouldReorder(kind, from: from, to: to, records())
    }
    func wouldMove(_ ids: Set<UUID>, to kind: ViewKind) -> Bool { state.wouldMove(ids, to: kind, records()) }

    /// ⇧⌘M: Move to Anytime / Move to Inbox; `ids`: the context menu's rows.
    func move(_ ids: Set<UUID>? = nil) { apply(state.move(records(), ids: ids)) }
    /// Where Move would send the context menu's rows; nil: nowhere.
    func moveDestination(_ ids: Set<UUID>) -> ViewKind? { state.moveDestination(records(), ids: ids) }
    /// Rows dropped on the Inbox or Anytime in the sidebar. False: nothing moved.
    func move(_ ids: Set<UUID>, to kind: ViewKind) -> Bool {
        let effect = state.move(ids, to: kind, records())
        apply(effect)
        return !effect.changes.isEmpty
    }

    // MARK: Recently Deleted

    /// ⌫ on the list, a row's VoiceOver Delete: to Recently Deleted; in it,
    /// Delete Immediately after asking (`ListState.deleteKeyConfirms`).
    func deleteKey() {
        if state.deleteKeyConfirms(records()) { confirmDeleteImmediately() } else { deleteSelection() }
    }

    /// Edit's ⌘⌫ item: Delete, which is Recover in Recently Deleted (`MenuState.deleteTitle`).
    func deleteOrRecover() { apply(state.deleteOrRecover(now: now(), records())) }

    func recover() { apply(state.recover(records())) }

    /// Delete Immediately… (⌥⌘⌫, ⌫ and the context menu in Recently Deleted).
    func confirmDeleteImmediately() { ask(state.askDeleteImmediately(records())) }

    /// Empty Recently Deleted… (⇧⌘⌫, the view's toolbar button).
    func confirmEmpty() { ask(state.askEmpty(records())) }

    /// The sheet for what `ListState` now holds; its answer deletes exactly
    /// those tasks or lets them go (review trash.md must-fix 1).
    private func ask(_ confirmation: RecentlyDeleted.Confirmation?) {
        guard let confirmation else { return }
        Confirm.ask(confirmation) { [self] ok in
            if ok { apply(state.confirm(records())) } else { state.cancelConfirmation() }
        }
    }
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
        // Gone for good: no step may still name these tasks.
        if effect.clearsUndo {
            undoManager?.removeAllActions()
            undoIDs = []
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
        undoIDs.formUnion(step.ids)
        undoManager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.apply(model.state.perform(step, model.records())) }
        }
        undoManager.setActionName(step.name)
    }

    private func save() {
        do { try context.save() } catch { print("Doot: save failed: \(error)") }
        DockIcon.saved(self)
    }
}

/// The confirmation before a permanent delete (HIG: confirm what cannot be
/// undone): a sheet on the main window. The delete button is the default
/// (Return), as in Finder's Delete Immediately and Empty Trash; Cancel takes Esc.
enum Confirm {
    /// The alert on screen, if any (drive's `alert` steps read it).
    private(set) static var current: NSAlert?

    /// `answer(true)`: the delete button; `answer(false)`: Cancel or Esc.
    static func ask(_ c: RecentlyDeleted.Confirmation, answer: @escaping (Bool) -> Void) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = c.message
        alert.informativeText = c.info
        // Not `hasDestructiveAction`: AppKit then takes Return off the button,
        // and Finder's Delete Immediately and Empty Trash keep it.
        alert.addButton(withTitle: c.button)
        alert.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}"
        current = alert
        let done = { (response: NSApplication.ModalResponse) in
            current = nil
            answer(response == .alertFirstButtonReturn)
        }
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true && $0.isVisible })
            ?? NSApp.mainWindow {
            alert.beginSheetModal(for: window) { response in MainActor.assumeIsolated { done(response) } }
        } else {
            done(alert.runModal())
        }
    }
}
