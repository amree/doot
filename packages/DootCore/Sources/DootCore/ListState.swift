import Foundation

/// The main window's state and every task command: the view, the selection,
/// the open card, the date popover, and the undo step each command makes.
/// The app's `ListModel` adapts it to SwiftData and the window's
/// `UndoManager`; the menus, the list's keys and drive all reach it there.
///
/// Each command takes the tasks as they are and returns a `ListEffect`: the
/// store writes and at most one `UndoStep`. Undo and redo call `perform`,
/// which applies the step, shows what it touched (switching view if
/// needed) and returns the inverse as the next step.
@MainActor
public struct ListState: Equatable, Sendable {
    /// The view in the sidebar. The app opens on Today (RESEARCH Part 2, 3).
    public private(set) var view: ViewKind = .today
    public var selection: Set<UUID> = []
    /// The row last selected in each view, restored on coming back.
    private var lastSelection: [ViewKind: Set<UUID>] = [:]
    /// The row open as a card, if any.
    public private(set) var editor: Editor?
    /// The row (or open card) the date popover hangs from, if it is open.
    public var datePopoverID: UUID?
    /// The row (or open card) the link popover hangs from, if it is open.
    public var linkPopoverID: UUID?
    /// The row (or open card) the status popover hangs from, if it is open.
    public var statusPopoverID: UUID?

    /// The row (or card) whichever popover is open hangs from (one at a time).
    public var popoverID: UUID? { datePopoverID ?? linkPopoverID ?? statusPopoverID }
    /// Any of the three popovers is open: the task commands wait.
    public var popoverOpen: Bool { popoverID != nil }

    mutating func closePopovers() { (datePopoverID, linkPopoverID, statusPopoverID) = (nil, nil, nil) }
    /// The moment the lists are drawn for: which day is "today" for every
    /// view rule, the presets and Plan for Today. Moved by `dayChanged`. Timestamps
    /// (created, completed) take `now` from the caller.
    public private(set) var today: Date
    public var calendar: Calendar
    /// Tasks marked Done from In progress today: they keep their place in
    /// Today's In progress section until the day changes (PLAN 3.4).
    public private(set) var keptInProgress: Set<UUID> = []
    /// Tasks started (⌥⌘2, the status popover) on a row in Inbox or
    /// Upcoming or Anytime: they stay in that view, by their date, until the
    /// view changes or the day ends, as a Done row stays (DECISIONS, M4.5
    /// review fixes). So a second ⌥⌘2 toggles the same row back.
    public private(set) var keptInPlace: Set<UUID> = []
    /// New tasks saved in a view their date does not belong to ("call bank
    /// fri" in the Inbox): they stay in that view, grey with their date,
    /// until the view changes or the day ends, as a started row does
    /// (confirmed by the user, M5; it replaced "Return follows the task").
    public private(set) var keptNew: [UUID: ViewKind] = [:]
    /// Tasks saved while their link's title was being fetched, by fetch id,
    /// as they were saved. A late title renames only that task, and only if
    /// it is unchanged since (review M5 should-fix 2): otherwise an undo step
    /// holds the old title and the rename would be lost or undone wrongly.
    private var awaitingTitle: [UUID: TaskRecord] = [:]

    /// A row kept where it is though its home is elsewhere: drawn grey.
    public func isKeptInPlace(_ id: UUID) -> Bool { keptInPlace.contains(id) || keptNew[id] != nil }

    /// The tasks a confirmation sheet names while it is up (Delete
    /// Immediately, Empty). Every command waits until it is answered.
    public private(set) var pending: Set<UUID>?

    /// Settings > Fetch Link Titles, handed to the new task's draft.
    public var fetchLinkTitles = false

    /// The toolbar search field's text (PLAN 8.2.1). While it has a word the
    /// list shows the results instead of the view; not saved.
    public private(set) var query = ""
    public var isSearching: Bool { !Search.words(query).isEmpty }

    /// The open card.
    public enum Editor: Equatable, Sendable {
        /// An existing task's title.
        case title(TitleDraft)
        /// A task made by ⌘N that has not been closed yet: discarded if left
        /// empty. Its title is a `CaptureDraft`, the capture panel's draft
        /// (user rule: one implementation): date chip, removal, strip on save.
        case newTask(id: UUID, draft: CaptureDraft)

        public var id: UUID {
            switch self {
            case .title(let d): d.id
            case .newTask(let id, _): id
            }
        }

        /// The card's note.
        @MainActor public var note: String {
            get {
                switch self {
                case .title(let d): d.note
                case .newTask(_, let d): d.note
                }
            }
            set {
                switch self {
                case .title(var d): d.note = newValue; self = .title(d)
                case .newTask(let id, var d): d.setNote(newValue); self = .newTask(id: id, draft: d)
                }
            }
        }

        @MainActor public var text: String {
            get {
                switch self {
                case .title(let d): d.text
                case .newTask(_, let d): d.text
                }
            }
            set {
                switch self {
                case .title(var d): d.text = newValue; self = .title(d)
                case .newTask(let id, var d): d.setText(newValue); self = .newTask(id: id, draft: d)
                }
            }
        }

        /// The new task's draft, if this is one.
        public var draft: CaptureDraft? {
            if case .newTask(_, let d) = self { return d }
            return nil
        }

        public var isNew: Bool {
            if case .newTask = self { return true }
            return false
        }
    }

    public init(today: Date, calendar: Calendar) {
        (self.today, self.calendar) = (today, calendar)
    }

    public var editingID: UUID? { editor?.id }

    // MARK: Reading

    func info(_ t: TaskRecord) -> TaskInfo {
        TaskInfo(id: t.id, status: t.status, due: t.due?.start(in: calendar), createdAt: t.createdAt,
                 completedAt: t.completedAt, keptIn: keptNew[t.id], deletedAt: t.deletedAt, leftInbox: t.leftInbox,
                 sortIndex: t.sortIndex, planned: t.plannedDay?.start(in: calendar))
    }

    /// The sections of a view (this one by default, or the search results
    /// while searching), top to bottom. Search leaves deleted tasks out,
    /// except in Recently Deleted, where it finds only them (DECISIONS,
    /// Recently Deleted).
    public func sections(_ tasks: [TaskRecord], view kind: ViewKind? = nil) -> [ListSection] {
        if kind == nil, isSearching {
            let words = Search.words(query)
            let found = tasks.filter {
                $0.isDeleted == (view == .deleted) && Search.matches(words, title: $0.title, link: $0.url, note: $0.note)
            }
            if view == .deleted {
                return ViewRules.sections(.deleted, tasks: found.map(info), now: today, calendar: calendar)
            }
            return ViewRules.searchSections(tasks: found.map(info), now: today, calendar: calendar)
        }
        return ViewRules.sections(kind ?? view, tasks: tasks.map(info), markedDoneFromInProgress: keptInProgress,
                           keptInPlace: keptInPlace, now: today, calendar: calendar)
    }

    /// The count beside a section header (`ViewRules.headerCount`).
    public func headerCount(_ section: ListSection, _ tasks: [TaskRecord]) -> Int? {
        guard !isSearching else { return nil }
        return ViewRules.headerCount(section, view: view, tasks: tasks.map(info))
    }

    /// The current view's rows in display order.
    public func rows(_ tasks: [TaskRecord]) -> [UUID] {
        sections(tasks).flatMap(\.ids)
    }

    public func count(_ kind: ViewKind, _ tasks: [TaskRecord]) -> Int? {
        ViewRules.count(kind, tasks: tasks.map(info), keptInPlace: keptInPlace, now: today, calendar: calendar)
    }

    /// The toolbar subtitle of this view ("3 completed" counts the Done
    /// view's rows, so never a deleted task).
    public func subtitle(_ tasks: [TaskRecord]) -> String {
        ViewRules.subtitle(view, doneCount: sections(tasks, view: .done).flatMap(\.ids).count, now: today, calendar: calendar)
    }

    public func hasOverdue(_ tasks: [TaskRecord]) -> Bool {
        tasks.contains { ViewRules.isOverdue(info($0), now: today, calendar: calendar) }
    }

    public func menuState(_ tasks: [TaskRecord]) -> MenuState {
        MenuState(selected: selection.count, editing: editor != nil, hasOverdue: hasOverdue(tasks), view: view,
                  popover: popoverOpen, hasLink: !links(tasks).isEmpty, searching: isSearching,
                  deletedCount: tasks.count(where: \.isDeleted), confirming: pending != nil, moveTo: moveDestination(tasks),
                  editingNew: editor?.isNew == true, canMoveUp: canShift(by: -1, tasks), canMoveDown: canShift(by: 1, tasks),
                  planned: targetsPlanned(nil, tasks), planTitle: planTitle(nil, tasks), canPlan: canPlan(nil, tasks))
    }

    // MARK: Navigation and clock

    /// ⌘1–⌘7, ⌘} and ⌘{, the sidebar. Selection comes back to the row last
    /// selected in that view if it is still there, else the first row. An
    /// open card is closed first, keeping its title.
    public mutating func show(_ kind: ViewKind, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { $0.show(kind, &$1) }
    }

    // MARK: Search

    /// ⌘F: the card closes first (changes kept) and the popover too; focus
    /// goes to the field (the app's part).
    public mutating func beginSearch(_ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            s.closeEditor(&w)
            s.closePopovers()
        }
    }

    /// The field's text. The first character saves the view's row; each
    /// change selects the first result; emptying the field brings the view
    /// back with its own row (RESEARCH Part 4, 4).
    public mutating func setQuery(_ text: String, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            let was = s.isSearching
            if !was {
                s.closeEditor(&w)
                s.closePopovers()
                s.lastSelection[s.view] = s.selection
            }
            s.query = text
            if s.isSearching {
                s.selection = s.rows(w.tasks).first.map { [$0] } ?? []
            } else if was {
                s.restoreViewSelection(w.tasks)
            }
        }
    }

    /// Esc in the field or the results: the view and row from before.
    public mutating func endSearch(_ tasks: [TaskRecord]) -> ListEffect {
        setQuery("", tasks)
    }

    private mutating func leaveSearch(_ w: inout Work) {
        guard !query.isEmpty else { return }
        let was = isSearching
        query = ""
        if was { restoreViewSelection(w.tasks) }
    }

    private mutating func restoreViewSelection(_ tasks: [TaskRecord]) {
        selection = ListRules.ensureSelection(lastSelection[view] ?? [], in: rows(tasks))
    }

    /// J / K.
    public mutating func moveSelection(by delta: Int, _ tasks: [TaskRecord]) {
        if let id = ListRules.move(selection, in: rows(tasks), by: delta) { selection = [id] }
    }

    /// The list always has a selection when it has rows.
    public mutating func ensureSelection(in order: [UUID]) {
        let kept = ListRules.ensureSelection(selection, in: order)
        if kept != selection { selection = kept }
    }

    /// Midnight, a clock or time zone change, coming back to the app: Done
    /// rows leave and "today" moves. Nothing happens on the same day.
    @discardableResult
    public mutating func dayChanged(now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        guard !calendar.isDate(now, inSameDayAs: today) else { return ListEffect() }
        today = now
        keptInProgress = []
        let forget = forgetPlaces(tasks)
        keptInPlace = []
        keptNew = [:]
        if case .newTask(let id, var d) = editor {
            d.today = now
            editor = .newTask(id: id, draft: d)
        }
        var after = tasks
        after.apply(forget)
        ensureSelection(in: rows(after))
        return ListEffect(changes: forget)
    }

    /// The writes for rows leaving the place they were kept in (started in
    /// the Inbox, Upcoming or Anytime and still shown there): they land
    /// last in In progress now (user decision 2026-12-15). Read from
    /// `keptInPlace` at the moment they leave, so undo and redo, which put
    /// that set back with the records, need nothing else. No undo step of
    /// its own: undoing the status change puts the key back.
    private mutating func forgetPlaces(_ tasks: [TaskRecord]) -> [StoreChange] {
        var leaving = tasks.filter { keptInPlace.contains($0.id) && !$0.isDeleted && $0.status == .inProgress }
        guard !leaving.isEmpty else { return [] }
        placeLast(&leaving, among: tasks)
        return leaving.map { .update($0) }
    }

    /// Last among the tasks of their (new) group, its section and due day,
    /// in the order they showed: keys one `endStep` after the group's last,
    /// none for the first when it is alone there (user decision 2026-12-15:
    /// every group change lands a task last).
    private func placeLast(_ items: inout [TaskRecord], among tasks: [TaskRecord]) {
        let moving = Set(items.map(\.id))
        let order = rows(tasks)
        let position = { (r: TaskRecord) in (order.firstIndex(of: r.id) ?? Int.max, r.orderKey) }
        let others = tasks.filter { !moving.contains($0.id) && !$0.isDeleted }
        var placed: [TaskRecord] = []
        for i in items.indices.sorted(by: { position(items[$0]) < position(items[$1]) }) {
            var r = items[i]
            let group = orderGroup(r)
            let day = orderDay(r)
            let keys = (others + placed).filter { orderDay($0) == day && orderGroup($0) == group }.map(\.orderKey)
            r.sortIndex = keys.max().map { $0 + ManualOrder.endStep }
            items[i] = r
            placed.append(r)
        }
    }

    /// The group manual order is kept in: the section and the due day.
    private func placeGroup(_ t: TaskRecord) -> String { "\(orderGroup(t))-\(orderDay(t))" }

    /// The day part of a task's group: its due day, except in Today's own
    /// section (due today, or planned and not overdue), which is one group
    /// (coordinator decision 2026-12-15).
    private func orderDay(_ t: TaskRecord) -> String {
        let started = t.status == .inProgress || (t.status == .done && keptInProgress.contains(t.id))
        let start = calendar.startOfDay(for: today)
        if !started, ViewRules.home(info(t), markedDoneFromInProgress: keptInProgress, now: today, calendar: calendar) == .today,
           t.due.map({ $0.start(in: calendar) >= start }) ?? true {
            return "today"
        }
        return "\(t.due?.rawValue ?? 0)"
    }

    /// A task's section, for manual order: its home, and whether it is in
    /// Today's In progress part. A status change that changes it changes
    /// the task's group (user decision 2026-12-15).
    private func orderGroup(_ t: TaskRecord) -> String {
        let started = t.status == .inProgress || (t.status == .done && keptInProgress.contains(t.id))
        return "\(ViewRules.home(info(t), markedDoneFromInProgress: keptInProgress, now: today, calendar: calendar))-\(started)"
    }

    // MARK: The card

    /// ⌘N, the toolbar +, "+ New task": add a row dated to stay in this view
    /// (PLAN 3.4) and open it. In Done it adds to the Inbox.
    public mutating func newTask(id: UUID = UUID(), now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            s.closeEditor(&w)
            s.openNew(id: id, now: now, draft: CaptureDraft(today: s.today, calendar: s.calendar), &w)
        }
    }

    /// ⇧Return in a new task's card: save it by the draft's own ⇧Return
    /// decision (`CaptureDraft.save(keepOpen: true)`, the panel's too: the
    /// date chip carries over, "Added: …") and open the next new task below.
    /// The window stays in this view. Nothing typed: nothing happens (the
    /// owner beeps), as in the panel.
    public mutating func addAnother(id: UUID = UUID(), now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            guard case .newTask(let old, var draft) = s.editor, var record = w.record(old) else {
                s.closeEditor(&w)
                return s.openNew(id: id, now: now, draft: CaptureDraft(today: s.today, calendar: s.calendar), &w)
            }
            let pending = draft.link?.fetch
            guard case .save(let title, let due, let url, let note, _, let status, let planned) = draft.save(keepOpen: true)
            else { return }
            (record.title, record.due, record.url, record.note, record.plannedDay) = (title, due, url, note, planned)
            if planned != nil { record.leftInbox = true }
            record.setStatus(status, now: now)
            s.keepNew(record)
            w.write(.update(record))
            s.awaitTitle(pending, for: record)
            w.register("New Task", .remove([old]))
            s.editor = nil
            s.openNew(id: id, now: now, draft: draft, &w)
        }
    }

    /// A new task whose date belongs in another view stays in this one.
    /// All shows every open task, so nothing needs keeping there.
    private mutating func keepNew(_ record: TaskRecord) {
        guard view != .all else { return }
        if ViewRules.home(info(record), now: today, calendar: calendar) != view { keptNew[record.id] = view }
    }

    /// Adds a row dated to stay in this view (PLAN 3.4) and opens `draft` on it.
    private mutating func openNew(id: UUID, now: Date, draft: CaptureDraft, _ w: inout Work) {
        closePopovers()
        leaveSearch(&w)
        if view == .done || view == .deleted { show(.inbox, &w) }
        let due = ViewRules.newTaskDue(view, now: today, calendar: calendar).map { CalendarDay($0, calendar: calendar) }
        // Added in Anytime it is sorted already; anywhere else undated it is the Inbox's.
        w.write(.insert(TaskRecord(id: id, title: "", due: due, createdAt: now, leftInbox: view == .anytime)))
        selection = [id]
        var d = draft
        (d.today, d.calendar, d.defaultDue) = (today, calendar, due)
        editor = .newTask(id: id, draft: d)
    }

    /// Return or double-click on a row: open it as a card (the selected row
    /// when `id` is nil).
    public mutating func openTask(_ id: UUID? = nil, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            // A deleted task is read only until it is recovered, as in Notes.
            guard let id = id ?? s.rows(w.tasks).first(where: s.selection.contains), w.record(id)?.isDeleted == false
            else { return }
            s.closeEditor(&w)
            guard let record = w.record(id) else { return }
            s.selection = [id]
            s.editor = .title(TitleDraft(id: id, title: record.title, note: record.note))
        }
    }

    /// The title field's text. A new task's draft may ask for a link fetch.
    @discardableResult
    public mutating func setDraft(_ text: String) -> CaptureDraft.FetchRequest? {
        guard editor?.isNew == true else { editor?.text = text; return nil }
        return editDraft { $0.setText(text) } ?? nil
    }

    /// The card's note field.
    public mutating func setNote(_ text: String) {
        if editor?.isNew == true { editDraft { $0.setNote(text) } } else { editor?.note = text }
    }

    /// The note field took or lost the keys (the footer's hints).
    public mutating func setNoteFocused(_ focused: Bool) {
        editDraft { $0.noteFocused = focused }
    }

    /// The owner said the draft's announcement.
    public mutating func draftAnnounced() { editDraft { $0.announced() } }

    /// The date chip's x.
    public mutating func removeDraftDate() { editDraft { $0.removeDate() } }
    /// The link chip's x.
    public mutating func removeDraftLink() { editDraft { $0.removeLink() } }
    /// ⌫ at the start of a new task's title: the link chip, then the date.
    public mutating func removeDraftChip() { editDraft { $0.removeLastChip() } }
    /// The "Added: …" line timed out.
    public mutating func dismissAdded() { editDraft { $0.dismissAdded() } }

    /// A paste into a new task's title: the pasted words are not read as a
    /// date, and a link becomes the chip (`CaptureDraft.paste`).
    @discardableResult
    public mutating func pasteIntoDraft(before: String, after: String, clipboardTitle: String? = nil) -> CaptureDraft.FetchRequest? {
        guard editor?.isNew == true else { return setDraft(after) }
        return editDraft { $0.paste(before: before, after: after, clipboardTitle: clipboardTitle) } ?? nil
    }

    /// A link fetch came back: the open draft takes it if it still waits for
    /// it; else a saved task with that link whose title is still the
    /// provisional one is renamed (paste, then Return before the fetch
    /// ended). No undo step: the user did not do it.
    public mutating func linkFetched(_ request: CaptureDraft.FetchRequest, _ result: LinkFetch?,
                                     _ tasks: [TaskRecord]) -> ListEffect {
        if editDraft({ $0.fetched(request, result) }) == true { return ListEffect() }
        guard let saved = awaitingTitle.removeValue(forKey: request.id), saved.id != editingID,
              saved.title == request.provisional, tasks.first(where: { $0.id == saved.id }) == saved,
              let title = CaptureDraft.lateTitle(request, result) else { return ListEffect() }
        var renamed = saved
        renamed.title = title
        return ListEffect(changes: [.update(renamed)])
    }

    /// The capture panel saved `record` while `request` was under way.
    public mutating func awaitTitle(_ request: CaptureDraft.FetchRequest?, for record: TaskRecord) {
        if let request { awaitingTitle[request.id] = record }
    }

    /// The links ⌘O opens: those of the open card, else of the selected rows.
    public func links(_ tasks: [TaskRecord]) -> [URL] {
        targets(nil, tasks).compactMap(\.url)
    }

    @discardableResult
    private mutating func editDraft<R>(_ change: (inout CaptureDraft) -> R) -> R? {
        guard case .newTask(let id, var d) = editor else { return nil }
        d.fetchEnabled = fetchLinkTitles
        let r = change(&d)
        editor = .newTask(id: id, draft: d)
        return r
    }

    /// The undo of a discarded new task opens its card on the next turn.
    public mutating func reopen(_ editor: Editor) {
        self.editor = editor
    }

    /// Return, ⌘↩, focus leaving the field, quitting, closing the window:
    /// keep the title (Esc is `cancelEditor`). An empty new task is
    /// discarded; an emptied existing title is left as it was. A new task's
    /// typed date wins over the view's, and the task stays in this view
    /// (`keptNew`) with the selection on it.
    public mutating func closeEditor(_ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in s.closeEditor(&w) }
    }

    /// Esc in the card (decided 2026-12-10, no confirmation; undo instead).
    /// A new task is discarded; if it had text, ⌘Z ("Undo Discard New Task")
    /// brings it back open with the text. An existing title goes back to what
    /// it was when the card opened; if it had changed, ⌘Z ("Undo Revert
    /// Title") puts the typed title in. With nothing typed it just closes.
    public mutating func cancelEditor(_ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            guard let editor = s.editor, let record = w.record(editor.id) else { return s.closeEditor(&w) }
            switch editor {
            case .newTask(let id, var draft):
                var snapshot = draft
                snapshot.cancelFetch()
                let typed = draft.discard()
                var fields = record
                fields.title = typed ?? ""
                s.editor = .newTask(id: id, draft: draft)
                s.closeEditor(&w)
                if typed != nil { w.register("Discard New Task", .reopenNew(fields, draft: snapshot)) }
            case .title(let draft):
                s.editor = nil
                var fields = record
                if case .revert(let typed) = draft.cancel(current: record.title) { fields.title = typed }
                if let note = draft.commitNote(current: record.note) { fields.note = note }
                guard fields != record else { return }
                w.register(fields.title != record.title ? "Revert Title" : "Revert Note", s.snapshot([fields]))
            }
        }
    }

    /// ⌫ on the list, ⌘⌫, Edit > Delete, the context menu: to Recently
    /// Deleted, every field kept. No confirmation; undo instead. The new task
    /// being written is discarded with no undo step, but only when it is what
    /// is selected (review M1, should-fix 7). Tasks already deleted are left
    /// alone (in Recently Deleted ⌫ asks to Delete Immediately: `deleteKeyConfirms`).
    public mutating func deleteSelection(now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            if case .newTask(let id, _) = s.editor, s.selection == [id] {
                s.emptyNewDraft()
                return s.closeEditor(&w)
            }
            let requested = s.selection
            s.closeEditor(&w)
            s.selection = requested
            var items = s.targets(nil, w.tasks)
            guard !items.isEmpty else { return }
            for i in items.indices { items[i].deletedAt = now }
            s.change(items, name: items.count == 1 ? "Delete Task" : "Delete \(items.count) Tasks", &w)
        }
    }

    // MARK: Recently Deleted

    /// The selected rows that are in Recently Deleted: what Recover and
    /// Delete Immediately act on.
    public func selectedDeleted(_ tasks: [TaskRecord]) -> [TaskRecord] {
        let byID = Dictionary(tasks.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return rows(tasks).filter(selection.contains).compactMap { byID[$0] }.filter(\.isDeleted)
    }

    /// ⌫ on the list in Recently Deleted asks to Delete Immediately, as Notes
    /// does; elsewhere it moves the selection to Recently Deleted.
    public func deleteKeyConfirms(_ tasks: [TaskRecord]) -> Bool {
        view == .deleted && !selectedDeleted(tasks).isEmpty
    }

    /// Recover (⌘⌫ in Recently Deleted, as Finder's Put Back; the menus):
    /// back to its home view with every field (`ViewRules.home`); the window
    /// stays in Recently Deleted. Undoable.
    public mutating func recover(_ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            var items = s.selectedDeleted(w.tasks)
            guard !items.isEmpty else { return }
            for i in items.indices {
                items[i].deletedAt = nil
            }
            s.change(items, name: items.count == 1 ? "Recover Task" : "Recover \(items.count) Tasks", &w)
        }
    }

    /// The Edit menu's ⌘⌫ item (`MenuState.deleteTitle`): Delete, which is
    /// Recover in Recently Deleted.
    public mutating func deleteOrRecover(now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        view == .deleted ? recover(tasks) : deleteSelection(now: now, tasks)
    }

    /// Delete Immediately… (⌫, ⌥⌘⌫): asks about the selected deleted rows
    /// and holds exactly those until `confirm` or `cancelConfirmation`
    /// (review trash.md must-fix 1). nil: nothing to ask about.
    public mutating func askDeleteImmediately(_ tasks: [TaskRecord]) -> RecentlyDeleted.Confirmation? {
        guard pending == nil else { return nil }
        let items = selectedDeleted(tasks)
        guard !items.isEmpty else { return nil }
        pending = Set(items.map(\.id))
        return RecentlyDeleted.deleteImmediately(count: items.count, title: items.first?.title)
    }

    /// Empty Recently Deleted… (⇧⌘⌫): asks about every deleted task there is now.
    public mutating func askEmpty(_ tasks: [TaskRecord]) -> RecentlyDeleted.Confirmation? {
        guard pending == nil else { return nil }
        let ids = Set(tasks.filter(\.isDeleted).map(\.id))
        guard !ids.isEmpty else { return nil }
        pending = ids
        return RecentlyDeleted.empty(count: ids.count)
    }

    /// The sheet's delete button: exactly the tasks it named, if they are
    /// still in Recently Deleted, gone for good, no undo. Never re-reads the
    /// selection.
    public mutating func confirm(_ tasks: [TaskRecord]) -> ListEffect {
        guard let ids = pending else { return ListEffect() }
        pending = nil
        let still = Set(tasks.filter { ids.contains($0.id) && $0.isDeleted }.map(\.id))
        return erase(still, tasks, clearsUndo: true)
    }

    /// The sheet's Cancel (or Esc).
    public mutating func cancelConfirmation() { pending = nil }

    /// On launch and on a new calendar day (`RecentlyDeleted.purgeDue`): the
    /// tasks whose 30 days are up, gone for good, except those an undo or
    /// redo step still names (`keeping`), which wait for a later purge. The
    /// undo history is left alone (review trash.md should-fix 4).
    public mutating func purge(now: Date, keeping: Set<UUID> = [], _ tasks: [TaskRecord]) -> ListEffect {
        erase(RecentlyDeleted.expired(tasks, now: now, calendar: calendar).subtracting(keeping), tasks, clearsUndo: false)
    }

    private mutating func erase(_ ids: Set<UUID>, _ tasks: [TaskRecord], clearsUndo: Bool) -> ListEffect {
        guard !ids.isEmpty else { return ListEffect() }
        let order = rows(tasks)
        if !selection.isDisjoint(with: ids) {
            let left = selection.subtracting(ids)
            selection = left.isEmpty ? ListRules.selection(afterRemoving: ids, from: order).map { [$0] } ?? [] : left
        }
        return ListEffect(changes: ids.sorted { $0.uuidString < $1.uuidString }.map { .delete($0) }, clearsUndo: clearsUndo)
    }

    // MARK: Status and dates (ids nil = the open card, else the selected rows in this view)

    /// Space, ⌥⌘3 and the status circle: Done ↔ Todo. A task marked Done from
    /// In progress today goes back to In progress, so Space twice leaves it
    /// as it was. With a card open it marks the open task and leaves the card
    /// open, so the title commits later as a step of its own.
    public mutating func toggleDone(_ ids: Set<UUID>? = nil, now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        let new = Status.toggledDone(statuses(ids, tasks))
        return run(tasks) { $0.setStatus(new, ids, now: now, restoreInProgress: true, &$1) }
    }

    /// ⌥⌘2: In progress ↔ Todo.
    public mutating func toggleInProgress(_ ids: Set<UUID>? = nil, now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        let new = Status.toggledInProgress(statuses(ids, tasks))
        return run(tasks) { $0.setStatus(new, ids, now: now, &$1) }
    }

    /// ⌥⌘1, the context menu, the status popover.
    public mutating func setStatus(_ new: Status, _ ids: Set<UUID>? = nil, now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { $0.setStatus(new, ids, now: now, &$1) }
    }

    /// Planned for today or a day gone by (it shows in Today for it).
    public func isPlanned(_ t: TaskRecord) -> Bool {
        ViewRules.isPlanned(t.plannedDay?.start(in: calendar), status: t.status, now: today, calendar: calendar)
    }

    /// The tasks Plan for Today acts on: the targets not Done (a Done
    /// task's plan counts for nothing; the item is off on Done rows).
    private func plannable(_ ids: Set<UUID>?, _ tasks: [TaskRecord]) -> [TaskRecord] {
        targets(ids, tasks).filter { $0.status != .done }
    }

    /// Whether every target is planned: the menu item then unplans. A ⌘N
    /// card's is its draft's plan.
    public func targetsPlanned(_ ids: Set<UUID>? = nil, _ tasks: [TaskRecord]) -> Bool {
        if newCard(ids) != nil, let d = editor?.draft { return d.plannedDay != nil }
        let t = plannable(ids, tasks)
        return !t.isEmpty && t.allSatisfy(isPlanned)
    }

    /// Whether Plan for Today has anything to act on (off on Done rows).
    public func canPlan(_ ids: Set<UUID>? = nil, _ tasks: [TaskRecord]) -> Bool {
        newCard(ids) != nil || !plannable(ids, tasks).isEmpty
    }

    /// The item's title: "Plan for Today"; when all are planned, "Remove
    /// from Today" if that takes them all out of Today, else "Unplan" (an
    /// In progress or due-today task stays in Today; decided by Claude).
    public func planTitle(_ ids: Set<UUID>? = nil, _ tasks: [TaskRecord]) -> String {
        guard targetsPlanned(ids, tasks) else { return "Plan for Today" }
        if newCard(ids) != nil { return "Remove from Today" }
        let leaves = plannable(ids, tasks).allSatisfy { t in
            var unplanned = t
            unplanned.plannedDay = nil
            return ViewRules.home(info(unplanned), now: today, calendar: calendar) != .today
        }
        return leaves ? "Remove from Today" : "Unplan"
    }

    /// ⌘T, bare T, Task > Plan for Today, the date popover's row: plan the
    /// targets for today, or, when all are planned already, unplan them
    /// (Things' "When: Today"; DECISIONS 2026-12-15). One undo step. A
    /// started task is not planned by being started.
    public mutating func togglePlanToday(_ ids: Set<UUID>? = nil, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            s.datePopoverID = nil
            let name = s.planTitle(ids, w.tasks)
            // A ⌘N card: its draft's plan, an undo step of its own; the card stays open.
            if s.newCard(ids) != nil, let d = s.editor?.draft {
                let day = d.plannedDay == nil ? CalendarDay(s.today, calendar: s.calendar) : nil
                return s.changeDraft(name, &w) { $0.setPlanned(day) }
            }
            var items = s.plannable(ids, w.tasks)
            guard !items.isEmpty else { return }
            let unplan = items.allSatisfy(s.isPlanned)
            let day = unplan ? nil : CalendarDay(s.today, calendar: s.calendar)
            // Planning leaves a task planned already (yesterday) as it is.
            items = items.filter { unplan ? $0.plannedDay != nil : !s.isPlanned($0) }
            for i in items.indices { items[i].setPlanned(day) }
            guard !items.isEmpty else { return }
            s.change(items, name: name, &w)
        }
    }

    /// ⇧⌘T, ⇧⌘D, the date popover (its Today preset is "due today").
    public mutating func setDue(_ day: CalendarDay?, _ ids: Set<UUID>? = nil, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { $0.setDue(day, ids, &$1) }
    }

    /// ⇧⌘R and the Overdue header's Reschedule: every overdue task to today, one step.
    public mutating func rescheduleOverdue(_ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            let day = CalendarDay(s.today, calendar: s.calendar)
            var items = w.tasks.filter { ViewRules.isOverdue(s.info($0), now: s.today, calendar: s.calendar) }
            guard !items.isEmpty else { return }
            for i in items.indices { items[i].setDue(day) }
            s.change(items, name: "Reschedule Overdue", &w)
        }
    }

    /// ⌘D, D, ⇧D, the date chip, the due text: open the date popover on `id`,
    /// else the open card, else the first selected row.
    /// Another row while a card is open: the card closes first, as for the
    /// status and link popovers (so the pick never dates the card).
    public mutating func openDatePopover(_ id: UUID? = nil, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            if let id, s.editingID != id {
                s.closeEditor(&w)
                s.selection = [id]
            }
            let target = id ?? s.editingID ?? s.rows(w.tasks).first { s.selection.contains($0) }
            (s.linkPopoverID, s.statusPopoverID) = (nil, nil)
            s.datePopoverID = w.tasks.first { $0.id == target }?.isDeleted == false ? target : nil
        }
    }

    /// S, ⇧⌘S Status…, the status chip: open the status popover on `id`,
    /// else the open card, else the first selected row; it acts on the open
    /// card or the whole selection, as the status commands do.
    /// On a ⌘N card it hangs from the draft's status pill and sets the
    /// draft's status. Another row while a card is open: the card closes first.
    public mutating func openStatusPopover(_ id: UUID? = nil, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            if let id, s.editingID != id {
                s.closeEditor(&w)
                s.selection = [id]
            }
            let target = id ?? s.editingID ?? s.rows(w.tasks).first { s.selection.contains($0) }
            (s.datePopoverID, s.linkPopoverID) = (nil, nil)
            s.statusPopoverID = w.tasks.first { $0.id == target }?.isDeleted == false ? target : nil
        }
    }

    /// The statuses the status popover acts on, for its starting highlight.
    public func statusTargets(_ tasks: [TaskRecord]) -> [Status] {
        if let d = editor?.draft { return [d.status] }
        return targets(nil, tasks).map(\.status)
    }

    /// 1, 2, 3, Return or a click in the status popover: set that status
    /// on the open card or the selection, one undo step, and close it.
    public mutating func pickStatus(_ new: Status, now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        statusPopoverID = nil
        return setStatus(new, nil, now: now, tasks)
    }

    // MARK: Copy

    /// ⌘C on the list: each target's title, and its link on the next line
    /// (RESEARCH Part 2), in list order. nil: nothing to copy. Rows in
    /// Recently Deleted are copied too: copying changes nothing.
    public func copyText(_ tasks: [TaskRecord]) -> String? {
        let byID = Dictionary(tasks.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let items = editingID.map { [byID[$0]].compactMap { $0 } } ?? rows(tasks).filter(selection.contains).compactMap { byID[$0] }
        guard !items.isEmpty else { return nil }
        return items.map { [$0.title, $0.url?.absoluteString].compactMap { $0 }.joined(separator: "\n") }.joined(separator: "\n")
    }

    /// ⌥⌘C Copy Link: the targets' links, one per line. nil: none.
    public func copyLinkText(_ tasks: [TaskRecord]) -> String? {
        let links = links(tasks)
        return links.isEmpty ? nil : links.map(\.absoluteString).joined(separator: "\n")
    }

    /// ⌘L, Edit Link…, the link chip, a row's host label, the context menu:
    /// open the link popover on `id`, else the open card, else the one
    /// selected row. Exactly one saved task: not a multi-selection, not a
    /// new task's card (its draft has its own link chip), never a deleted task.
    /// Another row while a card is open (its host label, the context menu,
    /// VoiceOver): the card closes first, keeping what was typed, as Return
    /// on another row does.
    public mutating func openLinkPopover(_ id: UUID? = nil, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            if let id, s.editingID != id {
                s.closeEditor(&w)
                s.selection = [id]
            }
            let target = id ?? s.editingID ?? (s.selection.count == 1 ? s.rows(w.tasks).first { s.selection.contains($0) } : nil)
            (s.datePopoverID, s.statusPopoverID) = (nil, nil)
            s.linkPopoverID = w.tasks.first { $0.id == target }?.isDeleted == false ? target : nil
        }
    }

    /// The link popover on a ⌘N card: the draft's link (its pill), with the
    /// draft's paste rule for the title. A fetch for the owner to start.
    public mutating func setDraftLink(_ url: URL?) -> CaptureDraft.FetchRequest? {
        linkPopoverID = nil
        return editDraft { $0.setLink(url) } ?? nil
    }

    /// The link popover's save (`LinkPopoverState.Submit`): its task's link,
    /// and its title when "Use title" was pressed, as one undo step. The
    /// popover closes. A card open on the task keeps what was typed in it;
    /// an untouched title field follows the new title.
    public mutating func setLink(_ url: URL?, title: String? = nil, _ tasks: [TaskRecord]) -> ListEffect {
        let id = linkPopoverID
        linkPopoverID = nil
        return run(tasks) { s, w in
            guard let id, var record = w.record(id), !record.isDeleted else { return }
            let old = record
            record.url = url
            if let title { record.title = title }
            guard record != old else { return }
            let name = url == old.url ? "Use Page Title" : url == nil ? "Remove Link" : old.url == nil ? "Add Link" : "Change Link"
            if let title, case .title(var d) = s.editor, d.id == id,
               d.text.trimmingCharacters(in: .whitespacesAndNewlines) == old.title {
                d.text = title
                s.editor = .title(d)
            }
            s.change([record], name: name, &w)
        }
    }

    /// A preset, a picked day or Return in the popover: set the date of the
    /// open card, else the selection, and close the popover.
    /// On a ⌘N card the popover sets the draft's date pill only, as a
    /// typed date does: the card stays open, and the saved task is kept in
    /// this view if its date belongs elsewhere (`keptNew`).
    public mutating func pickDate(_ day: CalendarDay?, _ tasks: [TaskRecord]) -> ListEffect {
        // On a ⌘N card the open card is the target: its draft (`setDue`).
        datePopoverID = nil
        return setDue(day, nil, tasks)
    }

    // MARK: Manual order

    /// Rows can be put in order by hand here: not in Done or Recently
    /// Deleted (by completion and deletion time), not in search results,
    /// not while a card is open or a sheet is up.
    public var canReorder: Bool {
        view != .done && view != .deleted && !isSearching && editor == nil && pending == nil && !popoverOpen
    }

    /// A drag within a section (List's move): the rows at `from` go before
    /// the row now at `to`, as `onMove` says. Only among the tasks with the
    /// same due day: a drop onto another day, or out of the group, changes
    /// nothing (manual order never moves a date; DECISIONS 2026-12-14). One
    /// undo step, "Move"; the moved rows stay selected.
    public mutating func reorder(_ kind: ListSection.Kind, from: IndexSet, to: Int, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in s.reorder(kind, from: from, to: to, &w) }
    }

    /// ⌥⌘↑ (`delta` -1) and ⌥⌘↓ (+1), Task > Move Up / Move Down: the
    /// selection, one block in one section, one place past its neighbour
    /// with the same due day. At the group's edge nothing happens.
    public mutating func shift(by delta: Int, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            guard s.canReorder, !s.selection.isEmpty,
                  let section = s.sections(w.tasks).first(where: { !$0.ids.filter(s.selection.contains).isEmpty })
            else { return }
            let at = section.ids.indices.filter { s.selection.contains(section.ids[$0]) }
            guard at.count == s.selection.count, let first = at.first, let last = at.last, last - first + 1 == at.count
            else { return }
            let to = delta < 0 ? first - 1 : last + 2
            guard to >= 0, to <= section.ids.count else { return }
            s.reorder(section.kind, from: IndexSet(at), to: to, &w)
        }
    }

    /// Whether a drop of these rows here would reorder anything (a dry run:
    /// no drop line and a refused drop otherwise).
    public func wouldReorder(_ kind: ListSection.Kind, from: IndexSet, to: Int, _ tasks: [TaskRecord]) -> Bool {
        var copy = self
        return copy.reorder(kind, from: from, to: to, tasks).undo != nil
    }

    /// Whether dropping these rows on the sidebar's Inbox or Anytime would
    /// move anything (the row lights up only then).
    public func wouldMove(_ ids: Set<UUID>, to dest: ViewKind, _ tasks: [TaskRecord]) -> Bool {
        var copy = self
        return copy.move(ids, to: dest, tasks).undo != nil
    }

    /// Whether Move Up / Move Down has somewhere to go (the menus).
    public func canShift(by delta: Int, _ tasks: [TaskRecord]) -> Bool {
        var copy = self
        return copy.shift(by: delta, tasks).undo != nil
    }

    private mutating func reorder(_ kind: ListSection.Kind, from: IndexSet, to: Int, _ w: inout Work) {
        guard canReorder, let section = sections(w.tasks).first(where: { $0.kind == kind }) else { return }
        let ids = section.ids
        guard !from.isEmpty, from.allSatisfy({ $0 < ids.count }), (0...ids.count).contains(to) else { return }
        let byID = Dictionary(w.tasks.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let moving = from.sorted().map { ids[$0] }
        // The group: the same due day, or Today's own section as a whole.
        let days = Dictionary(ids.compactMap { id in byID[id].map { (id, orderDay($0)) } }, uniquingKeysWith: { a, _ in a })
        let day = days[moving[0]]
        guard moving.allSatisfy({ days[$0] == day }) else { return }
        let movingSet = Set(moving)
        let rest = ids.filter { !movingSet.contains($0) }
        let pos = to - from.count(where: { $0 < to })
        let prev = pos > 0 ? rest[pos - 1] : nil
        let next = pos < rest.count ? rest[pos] : nil
        let inGroup = { (id: UUID?) in id.map { days[$0] == day } ?? false }
        // Within its own day's tasks, beside at least one of them.
        guard inGroup(prev) || inGroup(next) else { return }
        var final = rest
        final.insert(contentsOf: moving, at: pos)
        guard final != ids else { return }
        var updated: [TaskRecord]
        if let keys = ManualOrder.keys(count: moving.count, after: inGroup(prev) ? byID[prev!]!.orderKey : nil,
                                       before: inGroup(next) ? byID[next!]!.orderKey : nil) {
            updated = zip(moving, keys).map { id, key in
                var r = byID[id]!
                r.sortIndex = key
                return r
            }
        } else {
            let group = final.filter { inGroup($0) }
            let base = group.compactMap { byID[$0]?.orderKey }.min() ?? 0
            updated = zip(group, ManualOrder.renumbered(group.count, from: base)).map { id, key in
                var r = byID[id]!
                r.sortIndex = key
                return r
            }
        }
        change(updated, name: "Move", &w)
        selection = movingSet
        w.select = movingSet
    }

    // MARK: Inbox and Anytime

    /// Where Move (⇧⌘M) sends the selection (or the open card): Inbox to
    /// Anytime, Anytime to the Inbox; in All, to Anytime if any of its
    /// undated targets is in the Inbox, else back to the Inbox. Only undated
    /// Todo tasks move this way (`movable`). nil, the item off: no such
    /// target, another view, a search, or a new task's card open (saving it
    /// would keep it in this view).
    /// `ids`: the context menu's rows instead of the selection.
    public func moveDestination(_ tasks: [TaskRecord], ids: Set<UUID>? = nil) -> ViewKind? {
        guard !isSearching, editor?.isNew != true else { return nil }
        let undated = targets(ids, tasks).filter { Self.movable($0) && $0.due == nil }
        guard !undated.isEmpty else { return nil }
        switch view {
        case .inbox: return .anytime
        case .anytime: return .inbox
        case .all: return undated.contains { !$0.leftInbox } ? .anytime : .inbox
        default: return nil
        }
    }

    /// ⇧⌘M, Task > Move to Anytime / Move to Inbox: the undated targets go
    /// there, one undo step. The rows leave the view at once (the point is
    /// clearing the Inbox; not the "kept in place" rule), and the selection
    /// goes to the next row.
    public mutating func move(_ tasks: [TaskRecord], ids: Set<UUID>? = nil) -> ListEffect {
        guard let dest = moveDestination(tasks, ids: ids) else { return ListEffect() }
        let undated = Set(targets(ids, tasks).filter { $0.due == nil }.map(\.id))
        return move(undated, to: dest, tasks)
    }

    /// Only a Todo task can be moved to the Inbox or Anytime: an In progress
    /// one lives in Today whatever it is, and a Done one only in Done once
    /// its day ends, so moving either would change nothing you can see.
    static func movable(_ t: TaskRecord) -> Bool { t.status == .todo }

    /// The rows a drag that starts on `id` carries: the whole selection if
    /// the row is in it, else just that row (as Finder drags).
    public func dragged(_ id: UUID) -> Set<UUID> {
        selection.contains(id) ? selection : [id]
    }

    /// Rows dropped on the Inbox or Anytime in the sidebar: they go there,
    /// one undo step. A dated task loses its date, since a date would put it
    /// in Today or Upcoming. Other views take no drop.
    public mutating func move(_ ids: Set<UUID>, to dest: ViewKind, _ tasks: [TaskRecord]) -> ListEffect {
        guard dest == .inbox || dest == .anytime else { return ListEffect() }
        let sorted = dest == .anytime
        return run(tasks) { s, w in
            var items = s.targets(ids, w.tasks).filter {
                Self.movable($0) && ($0.due != nil || $0.leftInbox != sorted || $0.plannedDay != nil)
            }
            guard !items.isEmpty else { return }
            for i in items.indices {
                // A plan would keep it in Today: it goes too.
                (items[i].due, items[i].leftInbox, items[i].plannedDay) = (nil, sorted, nil)
                s.keptNew[items[i].id] = nil
            }
            s.change(items, name: "Move to \(dest.title)", &w)
        }
    }

    // MARK: Undo and redo

    /// Applies an undo or redo step, shows what it touched, and returns its
    /// inverse as the effect's `undo`.
    public mutating func perform(_ step: UndoStep, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            for part in step.parts.reversed() {
                switch part {
                case .restore(let records, let kept, let inPlace):
                    s.replace(records, kept: kept, inPlace: inPlace, name: step.name, &w)
                case .reinsert(let records): s.insert(records, name: step.name, &w)
                case .remove(let ids): s.delete(ids, name: step.name, &w)
                case .reopenNew(let record, let draft): s.reopenNew(record, draft: draft, name: step.name, &w)
                case .discardNew(let record, let draft): s.discardNew(record, draft: draft, name: step.name, &w)
                case .draft(let id, let draft): s.restoreDraft(id, draft, name: step.name, &w)
                }
            }
            // A "Move": the moved rows only, not the day's group it renumbered.
            if let only = step.select {
                w.select = only
                let shown = only.intersection(s.rows(w.tasks))
                if !shown.isEmpty { s.selection = shown }
            }
        }
    }

    /// The capture panel's save. Undated, it lands in the Inbox (PLAN 3.4);
    /// with a date phrase, in the views of its day. Its flag stays unset: the
    /// flag only matters without a date, and clearing a date sets it
    /// (`TaskRecord.setDue`), so a dated task is sorted in effect. No undo step and no
    /// selection change: the capture happens in another app, and the main
    /// window stays as it was (RESEARCH Part 2, 3 and 7).
    public static func capture(_ title: String, due: CalendarDay?, url: URL? = nil, note: String = "", status: Status = .todo,
                               id: UUID = UUID(), now: Date) -> StoreChange {
        var record = TaskRecord(id: id, title: title, due: due, url: url, createdAt: now, note: note)
        record.setStatus(status, now: now)
        return .insert(record)
    }

    // MARK: Inside one command

    /// The tasks as a command changes them, the writes so far, and the undo
    /// parts it registered: one `UndoManager` group.
    struct Work {
        var tasks: [TaskRecord]
        var changes: [StoreChange] = []
        var parts: [UndoStep.Part] = []
        var name = ""
        var reopen: Editor?
        /// What undo and redo of this step select (`UndoStep.select`).
        var select: Set<UUID>?

        func record(_ id: UUID) -> TaskRecord? { tasks.first { $0.id == id } }

        mutating func write(_ change: StoreChange) {
            changes.append(change)
            tasks.apply([change])
        }

        /// Like `registerUndo` plus `setActionName`: the last name wins.
        mutating func register(_ name: String, _ part: UndoStep.Part) {
            parts.append(part)
            self.name = name
        }
    }

    private mutating func run(_ tasks: [TaskRecord], _ body: (inout ListState, inout Work) -> Void) -> ListEffect {
        // Under a confirmation sheet nothing else may change (review trash.md must-fix 1).
        guard pending == nil else { return ListEffect() }
        var w = Work(tasks: tasks)
        body(&self, &w)
        // A popover whose row went away (a discarded new task, a delete)
        // closes, so the window is never left waiting on one that is not shown.
        if let id = popoverID, w.record(id)?.isDeleted != false { closePopovers() }
        return ListEffect(changes: w.changes,
                          undo: w.parts.isEmpty ? nil : UndoStep(name: w.name, parts: w.parts, select: w.select),
                          reopen: w.reopen)
    }

    private mutating func show(_ kind: ViewKind, _ w: inout Work) {
        // ⌘1–⌘7 and the sidebar leave a search, even for the view it came from.
        leaveSearch(&w)
        guard kind != view else { return }
        closeEditor(&w)
        closePopovers()
        lastSelection[view] = selection
        view = kind
        for change in forgetPlaces(w.tasks) { w.write(change) }
        keptInPlace = []
        keptNew = [:]
        selection = ListRules.ensureSelection(lastSelection[kind] ?? [], in: rows(w.tasks))
    }

    private mutating func closeEditor(_ w: inout Work) {
        guard let editor else { return }
        self.editor = nil
        guard var record = w.record(editor.id) else { return }
        switch editor {
        case .newTask(let id, var draft):
            // The draft is the truth for its date: the view's day as its
            // default, and ⇧⌘T, ⇧⌘D or its pill set on it (`setDue`); ⌘T its plan.
            var snapshot = draft
            snapshot.cancelFetch()
            let pending = draft.link?.fetch
            switch draft.save(keepOpen: false) {
            case .save(let title, let due, let url, let note, _, let status, let planned):
                (record.title, record.due, record.url, record.note, record.plannedDay) = (title, due, url, note, planned)
                if planned != nil { record.leftInbox = true }
                // The status pill (a new task is created in this moment).
                record.setStatus(status, now: record.createdAt)
                keepNew(record)
                w.write(.update(record))
                awaitTitle(pending, for: record)
                w.register("New Task", .remove([id]))
            case let decision:
                let order = rows(w.tasks)
                w.write(.delete(id))
                selection = ListRules.selection(afterRemoving: [id], from: order).map { [$0] } ?? []
                // A note with no title is discarded like an empty task, but
                // ⌘Z brings it back open (RESEARCH Part 5, 2).
                if decision == .beep { w.register("Discard New Task", .reopenNew(record, draft: snapshot)) }
            }
        case .title(let draft):
            let old = record
            if case .rename(let title) = draft.commit(current: record.title) { record.title = title }
            if let note = draft.commitNote(current: record.note) { record.note = note }
            guard record != old else { return }
            let order = rows(w.tasks)
            w.write(.update(record))
            w.register(record.title != old.title ? "Edit Title" : "Edit Note", snapshot([old]))
            // A result whose new title or note no longer matches leaves the
            // results; the selection moves on (RESEARCH Part 4, 4).
            if selection == [record.id], !rows(w.tasks).contains(record.id) {
                selection = ListRules.selection(afterRemoving: [record.id], from: order).map { [$0] } ?? []
            }
        }
    }

    /// The tasks a command acts on: `ids`, else the open card, else the
    /// selected rows that are in this view (never a task off screen). Never
    /// a deleted task: it is read only until recovered.
    private func targets(_ ids: Set<UUID>?, _ tasks: [TaskRecord]) -> [TaskRecord] {
        if let wanted = ids ?? editingID.map({ [$0] }) {
            return tasks.filter { wanted.contains($0.id) && !$0.isDeleted }
        }
        let byID = Dictionary(tasks.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return rows(tasks).filter(selection.contains).compactMap { byID[$0] }.filter { !$0.isDeleted }
    }

    private mutating func setStatus(_ new: Status, _ ids: Set<UUID>?, now: Date, restoreInProgress: Bool = false,
                                    _ w: inout Work) {
        let name = switch new {
        case .done: "Mark as Done"
        case .inProgress: "Mark as In Progress"
        case .todo: "Mark as Todo"
        }
        // A ⌘N card: its draft's status pill, an undo step of its own.
        if newCard(ids) != nil { return changeDraft(name, &w) { $0.setStatus(new) } }
        var items = targets(ids, w.tasks).filter { $0.status != new }
        guard !items.isEmpty else { return }
        let before = snapshot(items)
        let visible = Set(rows(w.tasks))
        var keepPlace: Set<UUID> = []
        for i in items.indices {
            let id = items[i].id
            if keptInPlace.contains(id) { keepPlace.insert(id) }
            if new == .done, items[i].status == .inProgress { keptInProgress.insert(id) }
            let back = restoreInProgress && new == .todo && keptInProgress.contains(id)
            if new != .done { keptInProgress.remove(id) }
            let status = back ? Status.inProgress : new
            if status == .inProgress, [.inbox, .upcoming, .anytime].contains(view), visible.contains(id) { keptInPlace.insert(id) }
            if status == .todo { keptInPlace.remove(id) }
            items[i].setStatus(status, now: now, calendar: calendar)
            // A row kept in place (now, or until now: toggled back) has not
            // left its place: its key stays. It lands last when it leaves.
            if keptInPlace.contains(id) { keepPlace.insert(id) }
        }
        change(items, name: name, before: before, keepPlace: keepPlace, &w)
    }

    private mutating func setDue(_ day: CalendarDay?, _ ids: Set<UUID>?, _ w: inout Work) {
        // A ⌘N card: its draft's date pill, an undo step of its own.
        if newCard(ids) != nil { return changeDraft(day == nil ? "Clear Date" : "Set Date", &w) { $0.setDate(day) } }
        var items = targets(ids, w.tasks).filter { $0.due != day }
        guard !items.isEmpty else { return }
        let later = day.map { $0.start(in: calendar) >= ViewRules.tomorrow(now: today, calendar: calendar) } ?? false
        for i in items.indices {
            // A date after today takes a plan of today or earlier off Today.
            if later, isPlanned(items[i]) { items[i].plannedDay = nil }
            items[i].setDue(day)
        }
        change(items, name: day == nil ? "Clear Date" : "Set Date", &w)
    }

    /// One undoable change to some tasks (`updated` are their new fields). A
    /// row that leaves the view hands the selection to its neighbour
    /// (RESEARCH Part 2, 3); an open card whose row leaves is closed, its
    /// title committing in this step, which keeps this name.
    /// A task whose group (section and due day) changes lands last there
    /// (`placeLast`; user decision 2026-12-15), except those in `keepPlace`.
    private mutating func change(_ updated: [TaskRecord], name: String, before: UndoStep.Part? = nil,
                                 keepPlace: Set<UUID> = [], _ w: inout Work) {
        let order = rows(w.tasks)
        let old = before ?? snapshot(updated.compactMap { w.record($0.id) })
        var updated = updated
        let moved = updated.indices.filter { i in
            !keepPlace.contains(updated[i].id)
                && w.record(updated[i].id).map { placeGroup($0) != placeGroup(updated[i]) } == true
        }
        if !moved.isEmpty {
            var landing = moved.map { updated[$0] }
            placeLast(&landing, among: w.tasks)
            for (i, r) in zip(moved, landing) { updated[i] = r }
        }
        updated.forEach { w.write(.update($0)) }
        w.register(name, old)
        let visible = Set(rows(w.tasks))
        if let id = editingID, !visible.contains(id) {
            closeEditor(&w)
            w.name = name
        }
        if !selection.isEmpty, selection.isDisjoint(with: visible) {
            selection = ListRules.selection(afterRemoving: selection, from: order).map { [$0] } ?? []
        }
    }

    // MARK: A ⌘N card's properties

    /// The open ⌘N card, when the command acts on it alone (`ids` nil means
    /// the open card). Its status and date are its draft's (the pills), set
    /// the same way by a pill, ⌥⌘1–⌥⌘3, its circle, ⇧⌘T, ⇧⌘D and the
    /// date popover; the record waits for the save (review of the pills).
    private func newCard(_ ids: Set<UUID>?) -> UUID? {
        guard case .newTask(let id, _) = editor else { return nil }
        return ids.map { $0 == [id] ? id : nil } ?? id
    }

    /// The statuses a toggle reads: a ⌘N card's draft, else the targets'.
    private func statuses(_ ids: Set<UUID>?, _ tasks: [TaskRecord]) -> [Status] {
        if newCard(ids) != nil, let d = editor?.draft { return [d.status] }
        return targets(ids, tasks).map(\.status)
    }

    /// Changes a ⌘N card's draft as one undo step that puts the whole draft
    /// back (its typed phrase read again too). Nothing changed: no step.
    private mutating func changeDraft(_ name: String, _ w: inout Work, _ change: (inout CaptureDraft) -> Void) {
        guard case .newTask(let id, var before) = editor else { return }
        editDraft(change)
        guard editor?.draft != before else { return }
        before.cancelFetch()
        w.register(name, .draft(id, before))
    }

    /// Undo and redo of a draft step, while that card is still open.
    private mutating func restoreDraft(_ id: UUID, _ draft: CaptureDraft, name: String, _ w: inout Work) {
        guard case .newTask(let open, var current) = editor, open == id else {
            return w.register(name, .draft(id, draft))
        }
        current.cancelFetch()
        editor = .newTask(id: id, draft: draft)
        w.register(name, .draft(id, current))
    }

    // MARK: Undoable primitives (each registers its own inverse)

    private mutating func delete(_ ids: Set<UUID>, name: String, _ w: inout Work) {
        let order = rows(w.tasks)
        let gone = ids.compactMap(w.record)
        gone.forEach { w.write(.delete($0.id)) }
        // Only when the selection lost rows: undo in another view leaves it be.
        if !selection.isDisjoint(with: ids) {
            selection = ListRules.selection(afterRemoving: ids, from: order).map { [$0] } ?? []
        }
        w.register(name, .reinsert(gone))
    }

    private mutating func insert(_ records: [TaskRecord], name: String, _ w: inout Work) {
        records.forEach { w.write(.insert($0)) }
        let ids = Set(records.map(\.id))
        reveal(ids, &w)
        w.register(name, .remove(ids))
    }

    private mutating func replace(_ records: [TaskRecord], kept: Set<UUID>, inPlace: Set<UUID>, name: String,
                                  _ w: inout Work) {
        // A step that did not move a task to another group (a rename, a
        // note) keeps the place it has now: its snapshot's key may be from
        // before the row left a place it was kept in. "Move" steps restore it.
        let found = records.filter { w.record($0.id) != nil }.map { r -> TaskRecord in
            guard name != "Move", let now = w.record(r.id), placeGroup(now) == placeGroup(r) else { return r }
            var kept = r
            kept.sortIndex = now.sortIndex
            return kept
        }
        let current = snapshot(found.compactMap { w.record($0.id) })
        // An open card whose title field is untouched (it reads the task's
        // title) follows the title undo or redo puts back, so closing the
        // card does not commit the undone title again. A field typed in is
        // never overwritten: the typing wins when the card closes.
        if case .title(var d) = editor, let restored = found.first(where: { $0.id == d.id }),
           let now = w.record(d.id), d.text.trimmingCharacters(in: .whitespacesAndNewlines) == now.title {
            d.text = restored.title
            editor = .title(d)
        }
        found.forEach { w.write(.update($0)) }
        for id in found.map(\.id) {
            if kept.contains(id) { keptInProgress.insert(id) } else { keptInProgress.remove(id) }
            // Kept in place only where rows are kept (after a view change
            // the row has left that place; review of the queue items).
            if inPlace.contains(id), [.inbox, .upcoming, .anytime].contains(view) { keptInPlace.insert(id) }
            else { keptInPlace.remove(id) }
        }
        reveal(Set(found.map(\.id)), &w)
        w.register(name, current)
    }

    /// What undo puts back for these tasks: their fields and their place.
    private func snapshot(_ records: [TaskRecord]) -> UndoStep.Part {
        let ids = Set(records.map(\.id))
        return .restore(records, kept: keptInProgress.intersection(ids), inPlace: keptInPlace.intersection(ids))
    }

    /// Back, open with its text, still new (so Esc discards it again and
    /// Return saves it as "New Task"). The card opens on the next turn.
    private mutating func reopenNew(_ record: TaskRecord, draft: CaptureDraft, name: String, _ w: inout Work) {
        closeEditor(&w)
        var stored = record
        stored.title = ""
        w.write(.insert(stored))
        reveal([record.id], &w)
        selection = [record.id]
        w.reopen = .newTask(id: record.id, draft: draft)
        w.register(name, .discardNew(record, draft: draft))
    }

    private mutating func discardNew(_ record: TaskRecord, draft: CaptureDraft, name: String, _ w: inout Work) {
        emptyNewDraft()
        closeEditor(&w)
        w.register(name, .reopenNew(record, draft: draft))
    }

    /// Empties a new task's whole draft (title, note, chips), so closing it
    /// discards it with no undo step of its own.
    private mutating func emptyNewDraft() {
        guard case .newTask(let id, var d) = editor else { return }
        _ = d.discard()
        editor = .newTask(id: id, draft: d)
    }

    /// Undo and redo select what they restored or changed. When none of it is
    /// in this view, switch to the first view that shows it (RESEARCH Part 3,
    /// 11), so the result is on screen. Every open task has one home, so it
    /// is always found (RESEARCH Part 6).
    private mutating func reveal(_ ids: Set<UUID>, _ w: inout Work) {
        // Undo during a search: among the results it stays; otherwise `show`
        // below ends the search, even into the same view (RESEARCH Part 4, 4).
        var visible = ids.intersection(rows(w.tasks))
        if visible.isEmpty, let kind = ViewRules.view(showing: ids, tasks: w.tasks.map(info),
                                                      markedDoneFromInProgress: keptInProgress,
                                                      keptInPlace: keptInPlace, now: today, calendar: calendar) {
            show(kind, &w)
            visible = ids.intersection(rows(w.tasks))
        }
        if !visible.isEmpty { selection = visible }
    }
}
