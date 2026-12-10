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
    /// The moment the lists are drawn for: which day is "today" for every
    /// view rule, the presets and ⌘T. Moved by `dayChanged`. Timestamps
    /// (created, completed) take `now` from the caller.
    public private(set) var today: Date
    public var calendar: Calendar
    /// Tasks marked Done from In progress today: they keep their place in
    /// Today's In progress section until the day changes (PLAN 3.4).
    public private(set) var keptInProgress: Set<UUID> = []
    /// Tasks started (P, ⇧⌘K, the status menu) on a row in Inbox or
    /// Upcoming: they stay in that view, by their date, until the view
    /// changes or the day ends, as a Done row stays (DECISIONS, M4.5 review
    /// fixes). So a second P toggles the same row back.
    public private(set) var keptInPlace: Set<UUID> = []
    /// New tasks saved in a view their date does not belong to ("call bank
    /// fri" in the Inbox): they stay in that view, grey with their date,
    /// until the view changes or the day ends, as a started row does
    /// (confirmed by the user, M5; it replaced "Return follows the task").
    public private(set) var keptNew: [UUID: ViewKind] = [:]

    /// A row kept where it is though its home is elsewhere: drawn grey.
    public func isKeptInPlace(_ id: UUID) -> Bool { keptInPlace.contains(id) || keptNew[id] != nil }

    /// Settings > Fetch Link Titles, handed to the new task's draft.
    public var fetchLinkTitles = false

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
                 completedAt: t.completedAt, keptIn: keptNew[t.id])
    }

    /// The sections of a view (this one by default), top to bottom.
    public func sections(_ tasks: [TaskRecord], view kind: ViewKind? = nil) -> [ListSection] {
        ViewRules.sections(kind ?? view, tasks: tasks.map(info), markedDoneFromInProgress: keptInProgress,
                           keptInPlace: keptInPlace, now: today, calendar: calendar)
    }

    /// The current view's rows in display order.
    public func rows(_ tasks: [TaskRecord]) -> [UUID] {
        sections(tasks).flatMap(\.ids)
    }

    public func count(_ kind: ViewKind, _ tasks: [TaskRecord]) -> Int? {
        ViewRules.count(kind, tasks: tasks.map(info), keptInPlace: keptInPlace, now: today, calendar: calendar)
    }

    public func hasOverdue(_ tasks: [TaskRecord]) -> Bool {
        tasks.contains { ViewRules.isOverdue(info($0), now: today, calendar: calendar) }
    }

    public func menuState(_ tasks: [TaskRecord]) -> MenuState {
        MenuState(selected: selection.count, editing: editor != nil, hasOverdue: hasOverdue(tasks), view: view,
                  popover: datePopoverID != nil, hasLink: !links(tasks).isEmpty)
    }

    // MARK: Navigation and clock

    /// ⌘1–⌘4, ⌘} and ⌘{, the sidebar. Selection comes back to the row last
    /// selected in that view if it is still there, else the first row. An
    /// open card is closed first, keeping its title.
    public mutating func show(_ kind: ViewKind, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { $0.show(kind, &$1) }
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
    public mutating func dayChanged(now: Date, _ tasks: [TaskRecord]) {
        guard !calendar.isDate(now, inSameDayAs: today) else { return }
        today = now
        keptInProgress = []
        keptInPlace = []
        keptNew = [:]
        if case .newTask(let id, var d) = editor {
            d.today = now
            editor = .newTask(id: id, draft: d)
        }
        ensureSelection(in: rows(tasks))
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
            draft.defaultDue = record.due
            guard case .save(let title, let due, let url, _) = draft.save(keepOpen: true) else { return }
            (record.title, record.due, record.url) = (title, due, url)
            s.keepNew(record)
            w.write(.update(record))
            w.register("New Task", .remove([old]))
            s.editor = nil
            s.openNew(id: id, now: now, draft: draft, &w)
        }
    }

    /// A new task whose date belongs in another view stays in this one.
    private mutating func keepNew(_ record: TaskRecord) {
        if ViewRules.home(info(record), now: today, calendar: calendar) != view { keptNew[record.id] = view }
    }

    /// Adds a row dated to stay in this view (PLAN 3.4) and opens `draft` on it.
    private mutating func openNew(id: UUID, now: Date, draft: CaptureDraft, _ w: inout Work) {
        datePopoverID = nil
        if view == .done { show(.inbox, &w) }
        let due = ViewRules.newTaskDue(view, now: today, calendar: calendar).map { CalendarDay($0, calendar: calendar) }
        w.write(.insert(TaskRecord(id: id, title: "", due: due, createdAt: now)))
        selection = [id]
        var d = draft
        (d.today, d.calendar, d.defaultDue) = (today, calendar, due)
        editor = .newTask(id: id, draft: d)
    }

    /// Return or double-click on a row: open it as a card (the selected row
    /// when `id` is nil).
    public mutating func openTask(_ id: UUID? = nil, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            guard let id = id ?? s.rows(w.tasks).first(where: s.selection.contains), w.record(id) != nil else { return }
            s.closeEditor(&w)
            guard let record = w.record(id) else { return }
            s.selection = [id]
            s.editor = .title(TitleDraft(id: id, title: record.title))
        }
    }

    /// The title field's text. A new task's draft may ask for a link fetch.
    @discardableResult
    public mutating func setDraft(_ text: String) -> CaptureDraft.FetchRequest? {
        guard editor?.isNew == true else { editor?.text = text; return nil }
        return editDraft { $0.setText(text) } ?? nil
    }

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
        guard let title = CaptureDraft.lateTitle(request, result) else { return ListEffect() }
        let changes = tasks.filter { $0.url == request.url && $0.title == request.provisional && $0.id != editingID }
            .map { t -> StoreChange in var t = t; t.title = title; return .update(t) }
        return ListEffect(changes: changes)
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
                guard case .revert(let typed) = draft.cancel(current: record.title) else { return }
                var fields = record
                fields.title = typed
                w.register("Revert Title", s.snapshot([fields]))
            }
        }
    }

    /// ⌫ on the list, ⌘⌫, Edit > Delete, the context menu. No confirmation;
    /// undo instead. The new task being written is discarded with no undo
    /// step, but only when it is what is selected (review M1, should-fix 7).
    public mutating func deleteSelection(_ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            if case .newTask(let id, _) = s.editor, s.selection == [id] {
                s.editor?.text = ""
                return s.closeEditor(&w)
            }
            let requested = s.selection
            s.closeEditor(&w)
            s.selection = requested
            let ids = s.selection.intersection(s.rows(w.tasks))
            guard !ids.isEmpty else { return }
            s.delete(ids, name: ids.count == 1 ? "Delete Task" : "Delete \(ids.count) Tasks", &w)
        }
    }

    // MARK: Status and dates (ids nil = the open card, else the selected rows in this view)

    /// Space, ⌘K and the status circle: Done ↔ Todo. A task marked Done from
    /// In progress today goes back to In progress, so Space twice leaves it
    /// as it was. With a card open it marks the open task and leaves the card
    /// open, so the title commits later as a step of its own.
    public mutating func toggleDone(_ ids: Set<UUID>? = nil, now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        let new = Status.toggledDone(targets(ids, tasks).map(\.status))
        return run(tasks) { $0.setStatus(new, ids, now: now, restoreInProgress: true, &$1) }
    }

    /// P and ⇧⌘K: In progress ↔ Todo.
    public mutating func toggleInProgress(_ ids: Set<UUID>? = nil, now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        let new = Status.toggledInProgress(targets(ids, tasks).map(\.status))
        return run(tasks) { $0.setStatus(new, ids, now: now, &$1) }
    }

    /// ⌥⌘K, the context menu, the status chip.
    public mutating func setStatus(_ new: Status, _ ids: Set<UUID>? = nil, now: Date, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { $0.setStatus(new, ids, now: now, &$1) }
    }

    /// ⌘T, ⇧⌘T, ⇧⌘I, the date popover.
    public mutating func setDue(_ day: CalendarDay?, _ ids: Set<UUID>? = nil, _ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { $0.setDue(day, ids, &$1) }
    }

    /// ⇧⌘R and the Overdue header's Reschedule: every overdue task to today, one step.
    public mutating func rescheduleOverdue(_ tasks: [TaskRecord]) -> ListEffect {
        run(tasks) { s, w in
            let day = CalendarDay(s.today, calendar: s.calendar)
            var items = w.tasks.filter { ViewRules.isOverdue(s.info($0), now: s.today, calendar: s.calendar) }
            guard !items.isEmpty else { return }
            for i in items.indices { items[i].due = day }
            s.change(items, name: "Reschedule Overdue", &w)
        }
    }

    /// ⇧⌘D, D, the date chip, the due text: open the date popover on `id`,
    /// else the open card, else the first selected row.
    public mutating func openDatePopover(_ id: UUID? = nil, _ tasks: [TaskRecord]) {
        if let id, editingID != id { selection = [id] }
        datePopoverID = id ?? editingID ?? rows(tasks).first { selection.contains($0) }
    }

    /// A preset, a picked day or Return in the popover: set the date of the
    /// open card, else the selection, and close the popover.
    public mutating func pickDate(_ day: CalendarDay?, _ tasks: [TaskRecord]) -> ListEffect {
        datePopoverID = nil
        return setDue(day, nil, tasks)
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
                }
            }
        }
    }

    /// The capture panel's save. Undated, it lands in the Inbox (PLAN 3.4);
    /// with a date phrase, in the views of its day. No undo step and no
    /// selection change: the capture happens in another app, and the main
    /// window stays as it was (RESEARCH Part 2, 3 and 7).
    public static func capture(_ title: String, due: CalendarDay?, url: URL? = nil, id: UUID = UUID(), now: Date) -> StoreChange {
        .insert(TaskRecord(id: id, title: title, due: due, url: url, createdAt: now))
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
        var w = Work(tasks: tasks)
        body(&self, &w)
        return ListEffect(changes: w.changes, undo: w.parts.isEmpty ? nil : UndoStep(name: w.name, parts: w.parts),
                          reopen: w.reopen)
    }

    private mutating func show(_ kind: ViewKind, _ w: inout Work) {
        guard kind != view else { return }
        closeEditor(&w)
        datePopoverID = nil
        lastSelection[view] = selection
        view = kind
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
            // The record's date is the view's, or one ⌘T gave the open card.
            draft.defaultDue = record.due
            if case .save(let title, let due, let url, _) = draft.save(keepOpen: false) {
                (record.title, record.due, record.url) = (title, due, url)
                keepNew(record)
                w.write(.update(record))
                w.register("New Task", .remove([id]))
            } else {
                let order = rows(w.tasks)
                w.write(.delete(id))
                selection = ListRules.selection(afterRemoving: [id], from: order).map { [$0] } ?? []
            }
        case .title(let draft):
            guard case .rename(let title) = draft.commit(current: record.title) else { return }
            let old = record
            record.title = title
            w.write(.update(record))
            w.register("Edit Title", snapshot([old]))
        }
    }

    /// The tasks a command acts on: `ids`, else the open card, else the
    /// selected rows that are in this view (never a task off screen).
    private func targets(_ ids: Set<UUID>?, _ tasks: [TaskRecord]) -> [TaskRecord] {
        if let wanted = ids ?? editingID.map({ [$0] }) {
            return tasks.filter { wanted.contains($0.id) }
        }
        let byID = Dictionary(tasks.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return rows(tasks).filter(selection.contains).compactMap { byID[$0] }
    }

    private mutating func setStatus(_ new: Status, _ ids: Set<UUID>?, now: Date, restoreInProgress: Bool = false,
                                    _ w: inout Work) {
        var items = targets(ids, w.tasks).filter { $0.status != new }
        guard !items.isEmpty else { return }
        let name = switch new {
        case .done: "Mark as Done"
        case .inProgress: "Mark as In Progress"
        case .todo: "Mark as Todo"
        }
        let before = snapshot(items)
        let visible = Set(rows(w.tasks))
        for i in items.indices {
            let id = items[i].id
            if new == .done, items[i].status == .inProgress { keptInProgress.insert(id) }
            let back = restoreInProgress && new == .todo && keptInProgress.contains(id)
            if new != .done { keptInProgress.remove(id) }
            let status = back ? Status.inProgress : new
            if status == .inProgress, view == .inbox || view == .upcoming, visible.contains(id) { keptInPlace.insert(id) }
            if status == .todo { keptInPlace.remove(id) }
            items[i].setStatus(status, now: now)
        }
        change(items, name: name, before: before, &w)
    }

    private mutating func setDue(_ day: CalendarDay?, _ ids: Set<UUID>?, _ w: inout Work) {
        var items = targets(ids, w.tasks).filter { $0.due != day }
        guard !items.isEmpty else { return }
        for i in items.indices { items[i].due = day }
        change(items, name: day == nil ? "Clear Date" : "Set Date", &w)
    }

    /// One undoable change to some tasks (`updated` are their new fields). A
    /// row that leaves the view hands the selection to its neighbour
    /// (RESEARCH Part 2, 3); an open card whose row leaves is closed, its
    /// title committing in this step, which keeps this name.
    private mutating func change(_ updated: [TaskRecord], name: String, before: UndoStep.Part? = nil, _ w: inout Work) {
        let order = rows(w.tasks)
        let old = before ?? snapshot(updated.compactMap { w.record($0.id) })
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
        let found = records.filter { w.record($0.id) != nil }
        let current = snapshot(found.compactMap { w.record($0.id) })
        found.forEach { w.write(.update($0)) }
        for id in found.map(\.id) {
            if kept.contains(id) { keptInProgress.insert(id) } else { keptInProgress.remove(id) }
            if inPlace.contains(id) { keptInPlace.insert(id) } else { keptInPlace.remove(id) }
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
        editor?.text = ""
        closeEditor(&w)
        w.register(name, .reopenNew(record, draft: draft))
    }

    /// Undo and redo select what they restored or changed. When none of it is
    /// in this view, switch to the first view that shows it (RESEARCH Part 3,
    /// 11), so the result is on screen. Every open task has one home, so it
    /// is always found (RESEARCH Part 6).
    private mutating func reveal(_ ids: Set<UUID>, _ w: inout Work) {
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
