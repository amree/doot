import Foundation
@testable import DootCore

/// The canvas's sample tasks, as the app's `SampleData.seed` makes them:
/// Inbox 3, Today 4 open (plus Book dentist, done today), Upcoming 10.
nonisolated func sampleTasks(_ cal: Calendar, now: Date) -> [TaskRecord] {
    func day(_ d: Int, _ m: Int = 12) -> CalendarDay { CalendarDay(year: m == 12 ? 2026 : 2027, month: m, day: d) }
    let done = { (d: Int) in cal.date(byAdding: .hour, value: 8, to: day(d).start(in: cal))! }
    let url = { (s: String) in URL(string: s) }
    let list: [(String, Status, CalendarDay?, Date?, URL?)] = [
        ("acme/api#42 Crash on launch", .todo, nil, nil, url("https://github.com/acme/api/issues/42")),
        ("Slack message (acme)", .todo, nil, nil, url("https://acme.slack.com/archives/C024BE91L/p1765350000")),
        ("Call the bank", .todo, nil, nil, nil),
        ("Update résumé", .done, day(7), done(7), nil),
        ("Reply to landlord about renewal", .todo, day(8), nil, url("message:%3C0A1B2C@mail.example.com%3E")),
        ("Order new keyboard", .done, day(9), done(9), nil),
        ("ENG-482 Fix webhook retry", .inProgress, day(10), nil, url("https://linear.app/acme/issue/ENG-482")),
        ("Send November invoice", .todo, day(10), nil, nil),
        ("Review launch checklist", .todo, day(10), nil, url("https://3.basecamp.com/123/buckets/456/todos/789")),
        ("Book dentist", .done, day(10), done(10), nil),
        ("Draft Q1 plan", .todo, day(11), nil, nil),
        ("Renew car insurance", .todo, day(12), nil, nil),
        ("Follow up on API thread", .todo, day(14), nil, url("https://acme.slack.com/archives/C024BE91L/p1765350001")),
        ("Prepare demo for sprint review", .todo, day(16), nil, nil),
        ("Submit expense report", .todo, day(18), nil, nil),
        ("Plan year-end review", .todo, day(21), nil, nil),
        ("Back up laptop", .todo, day(31), nil, nil),
        ("Renew domain name", .todo, day(4, 1), nil, nil),
        ("File quarterly taxes", .todo, day(15, 1), nil, nil),
        ("Renew passport", .todo, day(2, 3), nil, nil),
    ]
    return list.enumerated().map { i, t in
        TaskRecord(title: t.0, status: t.1, due: t.2, url: t.4, createdAt: now.addingTimeInterval(Double(i - list.count) * 60),
                   completedAt: t.3)
    }
}

/// `ListState` with what the app puts around it: the store (an array), the
/// window's undo and redo stacks (a new step clears redo, as `UndoManager`
/// does), the list view's "always a selection" fix after each command, and
/// the card opened on the next turn. Commands are named for their keys.
@MainActor
struct Harness {
    let cal = calendar()
    var clock: Date
    var state: ListState
    var tasks: [TaskRecord]
    var undos: [UndoStep] = []
    var redos: [UndoStep] = []
    /// The last command's effect, before the harness applied it.
    var last = ListEffect()

    /// Thursday 10 December 2026, 9:00, Monday weeks, in Today with the
    /// first row selected, as the app starts.
    init(seed: Bool = true, numbered: Int? = nil) {
        let now = cal.at(2026, 12, 10, 9)
        clock = now
        state = ListState(today: now, calendar: cal)
        if let numbered {
            tasks = (1...numbered).map { TaskRecord(title: "Task \($0)", createdAt: now.addingTimeInterval(Double($0 - numbered) * 60)) }
        } else {
            tasks = seed ? sampleTasks(cal, now: now) : []
        }
        state.ensureSelection(in: state.rows(tasks))
    }

    // MARK: Running commands

    mutating func run(_ command: (inout ListState, [TaskRecord]) -> ListEffect) {
        clock += 1
        last = command(&state, tasks)
        apply(last)
        if let undo = last.undo {
            undos.append(undo)
            redos = []
        }
    }

    mutating func undo() {
        guard let step = undos.popLast() else { return }
        last = state.perform(step, tasks)
        apply(last)
        last.undo.map { redos.append($0) }
    }

    mutating func redo() {
        guard let step = redos.popLast() else { return }
        last = state.perform(step, tasks)
        apply(last)
        last.undo.map { undos.append($0) }
    }

    private mutating func apply(_ effect: ListEffect) {
        tasks.apply(effect.changes)
        if let editor = effect.reopen { state.reopen(editor) }
        state.ensureSelection(in: state.rows(tasks))
    }

    mutating func show(_ kind: ViewKind) { run { $0.show(kind, $1) } }
    mutating func newTask() { run { [clock] in $0.newTask(now: clock, $1) } }
    mutating func open(_ title: String? = nil) {
        let id = title.map(self.id)
        run { $0.openTask(id, $1) }
    }
    mutating func type(_ text: String) { state.setDraft((state.editor?.text ?? "") + text) }
    mutating func setDraft(_ text: String) { state.setDraft(text) }
    mutating func returnKey() { run { $0.closeEditor($1) } }
    /// Focus leaving the field, quitting, closing the window.
    mutating func closeQuietly() { run { $0.closeEditor($1) } }
    mutating func removeDate() { state.removeDraftDate() }
    mutating func esc() { run { $0.cancelEditor($1) } }
    mutating func space() { run { [clock] in $0.toggleDone(now: clock, $1) } }
    mutating func p() { run { [clock] in $0.toggleInProgress(now: clock, $1) } }
    mutating func status(_ s: Status, _ titles: [String]? = nil) {
        let ids = titles.map { Set($0.map(id)) }
        run { [clock] in $0.setStatus(s, ids, now: clock, $1) }
    }
    mutating func delete() { run { [clock] in $0.deleteSelection(now: clock, $1) } }
    mutating func recover() { run { $0.recover($1) } }
    /// Asks, then confirms at once (the sheet's delete button).
    mutating func deleteImmediately() { _ = state.askDeleteImmediately(tasks); confirm() }
    mutating func emptyRecentlyDeleted() { _ = state.askEmpty(tasks); confirm() }
    mutating func confirm() { run { $0.confirm($1) } }
    mutating func purge(keeping: Set<UUID> = []) { run { [clock] in $0.purge(now: clock, keeping: keeping, $1) } }
    mutating func dueToday() { run { $0.setDue(CalendarDay($0.today, calendar: $0.calendar), nil, $1) } }
    mutating func dueTomorrow() {
        run { $0.setDue(CalendarDay(ViewRules.tomorrow(now: $0.today, calendar: $0.calendar), calendar: $0.calendar), nil, $1) }
    }
    mutating func clearDate() { run { $0.setDue(nil, nil, $1) } }
    /// ⇧⌘M: Move to Anytime / Move to Inbox.
    mutating func move() { run { $0.move($1) } }
    mutating func reschedule() { run { $0.rescheduleOverdue($1) } }
    mutating func popover(_ title: String? = nil) {
        let target = title.map(id)
        run { $0.openDatePopover(target, $1) }
    }
    /// S, ⇧⌘S, or the status chip of `title`'s row.
    mutating func statusPopover(_ title: String? = nil) {
        let target = title.map(id)
        run { $0.openStatusPopover(target, $1) }
    }
    /// ⌘L, or the link chip / host label of `title`'s row.
    mutating func linkPopover(_ title: String? = nil) {
        let target = title.map(id)
        run { $0.openLinkPopover(target, $1) }
    }
    mutating func pick(_ day: CalendarDay?) { run { $0.pickDate(day, $1) } }
    mutating func down(_ n: Int = 1) { for _ in 0..<n { state.moveSelection(by: 1, tasks) } }
    mutating func up(_ n: Int = 1) { for _ in 0..<n { state.moveSelection(by: -1, tasks) } }
    mutating func select(_ titles: String...) { state.selection = Set(titles.map(id)) }
    mutating func selectAll() { state.selection = Set(state.rows(tasks)) }
    mutating func dayChanged(_ y: Int, _ m: Int, _ d: Int) {
        clock = cal.at(y, m, d, 9)
        tasks.apply(state.dayChanged(now: clock, tasks).changes)
    }

    // MARK: Reading

    func id(_ title: String) -> UUID { tasks.first { $0.title == title }!.id }
    func record(_ title: String) -> TaskRecord? { tasks.first { $0.title == title } }
    /// In Recently Deleted.
    func isDeleted(_ title: String) -> Bool { record(title)?.isDeleted == true }
    func title(_ id: UUID) -> String { tasks.first { $0.id == id }!.title }
    /// The current view's rows, top to bottom.
    var rows: [String] { state.rows(tasks).map(title) }
    func rows(_ kind: ViewKind) -> [String] { state.sections(tasks, view: kind).flatMap(\.ids).map(title) }
    var selected: [String] { state.rows(tasks).filter(state.selection.contains).map(title) }
    var sections: [ListSection.Kind] { state.sections(tasks).map(\.kind) }
    func section(of title: String) -> ListSection.Kind? { state.sections(tasks).first { $0.ids.contains(id(title)) }?.kind }
    /// Inbox, Today, Upcoming.
    var counts: [Int] { [ViewKind.inbox, .today, .upcoming].compactMap { state.count($0, tasks) } }
    /// Every view's count, in sidebar order (Done has none).
    var allCounts: [Int?] { ViewKind.allCases.map { state.count($0, tasks) } }
    var undoName: String? { undos.last.map { "Undo \($0.name)" } }
    var redoName: String? { redos.last.map { "Redo \($0.name)" } }
    var editing: String? { state.editor?.text }
    func due(_ title: String) -> String? { record(title)?.due?.description }
    func statusOf(_ title: String) -> Status? { record(title)?.status }
    func day(_ y: Int, _ m: Int, _ d: Int) -> CalendarDay { CalendarDay(year: y, month: m, day: d) }
}
