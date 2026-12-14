import Foundation

/// The seven sidebar views, in sidebar order (PLAN 3.4). `⌘1`–`⌘7` and
/// `⌘}` `⌘{` follow it. Every open task is in exactly one of Inbox, Today,
/// Upcoming and Anytime, and in All; a deleted task is in Recently Deleted only.
public enum ViewKind: String, CaseIterable, Hashable, Sendable {
    case inbox, today, upcoming, anytime, done, all, deleted

    public var title: String {
        switch self {
        case .inbox: "Inbox"
        case .today: "Today"
        case .upcoming: "Upcoming"
        case .anytime: "Anytime"
        case .done: "Done"
        case .all: "All"
        case .deleted: "Recently Deleted"
        }
    }

    /// The view after (`by: 1`) or before (`by: -1`) this one, wrapping (`⌘}` / `⌘{`).
    public func next(by delta: Int) -> ViewKind {
        let all = Self.allCases
        let i = all.firstIndex(of: self)!
        return all[(i + delta + all.count) % all.count]
    }
}

/// The sections of Upcoming, in order. They do not overlap: each takes what
/// the one before it left, from tomorrow on (RESEARCH Part 6, 3).
public enum UpcomingRange: CaseIterable, Hashable, Sendable {
    case thisWeek, nextWeek, thisMonth, nextMonth, later

    public var title: String {
        switch self {
        case .thisWeek: "This Week"
        case .nextWeek: "Next Week"
        case .thisMonth: "This Month"
        case .nextMonth: "Next Month"
        case .later: "Later"
        }
    }
}

/// The fields of a task the view rules read. The app maps its `TodoItem` to this.
public struct TaskInfo: Equatable, Sendable {
    public var id: UUID
    public var status: Status
    public var due: Date?
    public var createdAt: Date
    public var completedAt: Date?
    /// A new task saved in a view its date does not belong to stays in that
    /// view until the view changes or the day ends (DECISIONS, M5).
    public var keptIn: ViewKind?
    /// In Recently Deleted since then (`RecentlyDeleted`).
    public var deletedAt: Date?
    /// Sorted out of the Inbox: undated, it is in Anytime (`TaskRecord.leftInbox`).
    public var leftInbox: Bool
    /// Its manual place (`TaskRecord.sortIndex`).
    public var sortIndex: Double?
    /// The start of the day it is planned for (`TaskRecord.plannedDay`).
    public var planned: Date?

    public init(id: UUID, status: Status, due: Date?, createdAt: Date, completedAt: Date?, keptIn: ViewKind? = nil,
                deletedAt: Date? = nil, leftInbox: Bool = false, sortIndex: Double? = nil, planned: Date? = nil) {
        (self.id, self.status, self.due, self.createdAt, self.completedAt, self.keptIn, self.deletedAt, self.leftInbox) =
            (id, status, due, createdAt, completedAt, keptIn, deletedAt, leftInbox)
        self.sortIndex = sortIndex
        self.planned = planned
    }
}

/// One section of a list: its header and its rows, in order.
public struct ListSection: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// Inbox: one section with no header.
        case plain
        case inProgress, overdue, today
        /// Upcoming: one section per range that has tasks.
        case upcoming(UpcomingRange)
        /// Done: one section per day it was completed (start of day).
        case day(Date)
        /// Search results: the tasks completed before today, under "Done".
        case done
        /// All: a home view's tasks under its name (Inbox first, then Upcoming, Anytime).
        case view(ViewKind)
    }

    public var kind: Kind
    public var ids: [UUID]

    public init(kind: Kind, ids: [UUID]) { (self.kind, self.ids) = (kind, ids) }
}

/// Which tasks each view shows, how they are grouped, and the counts.
/// Every function takes `now` and the calendar, so tests pin both.
public enum ViewRules {
    /// The half-open calendar period `[start, end)` that holds today
    /// (`offset` 0), or the one `offset` periods away: `.day`, `.weekOfYear`,
    /// `.month`. Weeks follow the calendar's `firstWeekday`. Used by the
    /// Upcoming ranges, the date presets and the parser's "next week".
    public static func period(_ unit: Calendar.Component, offset: Int = 0, now: Date,
                              calendar cal: Calendar) -> (start: Date, end: Date) {
        // Every boundary goes through startOfDay: where a DST change skips
        // midnight (Santiago, September) the day starts at 01:00, and adding
        // a unit to that would carry the 01:00 into the next boundary.
        let start = cal.dateInterval(of: unit, for: cal.startOfDay(for: now))!.start
        let s = cal.startOfDay(for: cal.date(byAdding: unit, value: offset, to: start)!)
        return (s, cal.startOfDay(for: cal.date(byAdding: unit, value: offset + 1, to: start)!))
    }

    /// The start of tomorrow: where Upcoming begins.
    public static func tomorrow(now: Date, calendar cal: Calendar) -> Date {
        period(.day, now: now, calendar: cal).end
    }

    /// The range `[start, end)` of an Upcoming section; empty (start == end)
    /// when the ranges before it took all of it, as This Week on a Sunday
    /// with Monday weeks. Later has no end (nil). Each range starts where the
    /// one before ended, so together they cover tomorrow on, once.
    public static func range(_ r: UpcomingRange, now: Date, calendar cal: Calendar) -> (start: Date, end: Date?) {
        let ends = [
            period(.weekOfYear, now: now, calendar: cal).end,
            period(.weekOfYear, offset: 1, now: now, calendar: cal).end,
            period(.month, now: now, calendar: cal).end,
            period(.month, offset: 1, now: now, calendar: cal).end,
        ]
        var start = tomorrow(now: now, calendar: cal)
        for (i, range) in UpcomingRange.allCases.enumerated() {
            guard i < ends.count else { break }
            let end = max(start, ends[i])
            if range == r { return (start, end) }
            start = end
        }
        return (start, nil)
    }

    /// The Upcoming section a due date falls in (nil before tomorrow).
    public static func upcomingRange(of due: Date, now: Date, calendar cal: Calendar) -> UpcomingRange? {
        UpcomingRange.allCases.first { r in
            let (start, end) = range(r, now: now, calendar: cal)
            return start <= due && end.map { due < $0 } ?? true
        }
    }

    /// The grey range beside an Upcoming header: "11 – 13 Dec", "28 Dec – 3 Jan",
    /// "Sun 13 Dec" for one day, "January" for a whole month. Later has none.
    public static func rangeLabel(_ r: UpcomingRange, now: Date, calendar cal: Calendar) -> String? {
        let (start, end) = range(r, now: now, calendar: cal)
        guard let end, start < end else { return nil }
        let last = cal.date(byAdding: .day, value: -1, to: end)!
        if cal.isDate(start, inSameDayAs: last) { return DateRules.format(start, "EEE d MMM", cal) }
        if let month = cal.dateInterval(of: .month, for: start), month.start == start,
           cal.startOfDay(for: month.end) == end {
            return DateRules.format(start, "MMMM", cal)
        }
        let sameMonth = cal.isDate(start, equalTo: last, toGranularity: .month)
        return "\(DateRules.format(start, sameMonth ? "d" : "d MMM", cal)) – \(DateRules.format(last, "d MMM", cal))"
    }

    /// Planned for today or a day gone by, and not Done (a Done task's plan
    /// counts for nothing): the one check for "planned" (home, rows, menus).
    public static func isPlanned(_ planned: Date?, status: Status, now: Date, calendar cal: Calendar) -> Bool {
        guard status != .done, let planned else { return false }
        return planned < tomorrow(now: now, calendar: cal)
    }

    /// Overdue: not Done and due before today.
    public static func isOverdue(_ t: TaskInfo, now: Date, calendar cal: Calendar) -> Bool {
        guard t.status != .done, t.deletedAt == nil, let due = t.due else { return false }
        return due < cal.startOfDay(for: now)
    }

    /// The one view a task lives in (RESEARCH Part 6, 4), in this order:
    /// deleted is Recently Deleted, whatever else it is; In progress (and Done from In progress today, `kept`) is Today,
    /// whatever its date; no date is Inbox, or Anytime once sorted out of it
    /// (`leftInbox`); due today or earlier is Today;
    /// anything later is Upcoming. Done tasks keep this home until the day
    /// they were completed ends; the Done view lists them too.
    /// `keptInPlace`: tasks started in Inbox or Upcoming that stay where they
    /// were, by their date, until the view changes or the day ends
    /// (DECISIONS, M4.5 review fixes).
    public static func home(_ t: TaskInfo, markedDoneFromInProgress kept: Set<UUID> = [], keptInPlace: Set<UUID> = [],
                            now: Date, calendar cal: Calendar) -> ViewKind {
        if t.deletedAt != nil { return .deleted }
        if let view = t.keptIn { return view }
        let started = t.status == .inProgress || (t.status == .done && kept.contains(t.id))
        if started, !keptInPlace.contains(t.id) { return .today }
        // Planned for today or a day gone by: Today (it rolls over; being
        // planned never makes it overdue; its due date still can).
        if isPlanned(t.planned, status: t.status, now: now, calendar: cal) { return .today }
        guard let due = t.due else { return t.leftInbox ? .anytime : .inbox }
        return due < tomorrow(now: now, calendar: cal) ? .today : .upcoming
    }

    /// The sections of a view, top to bottom. A task appears in one of Inbox,
    /// Today and Upcoming, once. Done tasks stay in place until the end of
    /// the day they were completed (PLAN 3.4); the Done view lists every
    /// completed task. `markedDoneFromInProgress`: tasks that went from In
    /// progress to Done today. They stay in Today's In progress section,
    /// where they were, rather than move (review M2, must-fix 1).
    public static func sections(_ kind: ViewKind, tasks: [TaskInfo], markedDoneFromInProgress kept: Set<UUID> = [],
                                keptInPlace: Set<UUID> = [], now: Date, calendar cal: Calendar) -> [ListSection] {
        let mine = tasks.filter {
            ($0.deletedAt != nil || ListRules.isVisible(status: $0.status, completedAt: $0.completedAt, now: now, calendar: cal))
                && home($0, markedDoneFromInProgress: kept, keptInPlace: keptInPlace, now: now, calendar: cal) == kind
        }
        let byDue = { (ts: [TaskInfo]) in
            ts.sorted { ListRules.precedes(due: $0.due, createdAt: $0.createdAt, sortIndex: $0.sortIndex,
                                           due: $1.due, createdAt: $1.createdAt, sortIndex: $1.sortIndex) }
        }
        // Today's own section is one manual-order group (due today and
        // planned alike; coordinator decision 2026-12-15): by hand only.
        let byKey = { (ts: [TaskInfo]) in
            ts.sorted { ListRules.precedes(due: nil, createdAt: $0.createdAt, sortIndex: $0.sortIndex,
                                           due: nil, createdAt: $1.createdAt, sortIndex: $1.sortIndex) }
        }
        let today = cal.startOfDay(for: now)
        let nonEmpty = { (parts: [(ListSection.Kind, [TaskInfo])]) in
            parts.filter { !$0.1.isEmpty }.map { ListSection(kind: $0.0, ids: $0.1.map(\.id)) }
        }
        switch kind {
        case .inbox, .anytime:
            return nonEmpty([(.plain, byDue(mine))])
        case .all:
            // Every open task, by its home: the Inbox first (what is not
            // sorted yet; user request 2026-12-15), then Today's sections,
            // Upcoming as one section by date, Anytime. A task done today
            // stays in its place, dimmed, as in its home (the same filter).
            let part = { (k: ViewKind) in
                sections(k, tasks: tasks, markedDoneFromInProgress: kept, keptInPlace: keptInPlace, now: now, calendar: cal)
                    .flatMap(\.ids)
            }
            let view = { (k: ViewKind) in [ListSection(kind: .view(k), ids: part(k))].filter { !$0.ids.isEmpty } }
            return view(.inbox)
                + sections(.today, tasks: tasks, markedDoneFromInProgress: kept, keptInPlace: keptInPlace, now: now, calendar: cal)
                + view(.upcoming) + view(.anytime)
        case .deleted:
            return nonEmpty([(.plain, RecentlyDeleted.order(mine))])
        case .done:
            let done = tasks.filter { $0.status == .done && $0.completedAt != nil && $0.deletedAt == nil }
                .sorted { $0.completedAt! > $1.completedAt! }
            var out: [ListSection] = []
            for t in done {
                let d = cal.startOfDay(for: t.completedAt!)
                if case .day(d) = out.last?.kind { out[out.count - 1].ids.append(t.id) }
                else { out.append(ListSection(kind: .day(d), ids: [t.id])) }
            }
            return out
        case .today:
            // In progress first, whatever its date; then overdue (Done ones
            // finished today stay there); then today's.
            // Only dated tasks reach the date sections (`home`); an undated
            // one would be a bug, and lands in Today rather than crashing.
            let isInProgress = { (t: TaskInfo) in t.status == .inProgress || (t.status == .done && kept.contains(t.id)) }
            let rest = mine.filter { !isInProgress($0) }
            return nonEmpty([
                (.inProgress, byDue(mine.filter(isInProgress))),
                (.overdue, byDue(rest.filter { t in t.due.map { $0 < today } ?? false })),
                (.today, byKey(rest.filter { t in t.due.map { $0 >= today } ?? true })),
            ])
        case .upcoming:
            let rows = byDue(mine)
            let first = UpcomingRange.allCases[0]
            let tomorrow = range(first, now: now, calendar: cal).0
            return nonEmpty(UpcomingRange.allCases.map { r in
                let (start, end) = range(r, now: now, calendar: cal)
                return (.upcoming(r), rows.filter { t in
                    guard let due = t.due else { return r == .later }
                    // Only a new task kept in place ("today" typed in
                    // Upcoming) is due before tomorrow here: the first section.
                    if due < tomorrow { return r == first }
                    return start <= due && end.map { due < $0 } ?? true
                })
            })
        }
    }

    /// The count beside a section header in Today (In progress, Overdue,
    /// Today; Fable workflow review, 2026-12-15): its rows not Done; nil
    /// elsewhere (Upcoming's ranges carry their dates, Done its day).
    public static func headerCount(_ section: ListSection, view: ViewKind, tasks: [TaskInfo]) -> Int? {
        guard view == .today, [.inProgress, .overdue, .today].contains(section.kind) else { return nil }
        let open = Set(tasks.filter { $0.status != .done }.map(\.id))
        return section.ids.count(where: open.contains)
    }

    /// The sidebar count: tasks in the view that are not Done. Inbox, Today,
    /// Upcoming and Anytime add up to the open tasks, All's count. Done has no count (nil).
    /// Recently Deleted counts every task in it, Done or not. The
    /// Done-from-In-progress set is not needed (it holds only Done tasks);
    /// a task started in place counts where it shows.
    public static func count(_ kind: ViewKind, tasks: [TaskInfo], keptInPlace: Set<UUID> = [], now: Date,
                             calendar cal: Calendar) -> Int? {
        guard kind != .done else { return nil }
        if kind == .deleted { return tasks.filter { $0.deletedAt != nil }.count }
        return tasks.filter {
            guard $0.status != .done else { return false }
            let h = home($0, keptInPlace: keptInPlace, now: now, calendar: cal)
            return kind == .all ? h != .deleted : h == kind
        }.count
    }

    /// The first view, in sidebar order, that shows any of `ids`: where undo
    /// goes when what it restored is not in the current view (RESEARCH Part 3,
    /// 11). Every open task has a home, so nil only for ids that are gone or
    /// a Done task with no completion date. Never Recently Deleted: redoing
    /// a delete must not jump there (DECISIONS, Recently Deleted). All comes
    /// after every home in this order, so it is never the answer.
    public static func view(showing ids: Set<UUID>, tasks: [TaskInfo], markedDoneFromInProgress kept: Set<UUID> = [],
                            keptInPlace: Set<UUID> = [], now: Date, calendar cal: Calendar) -> ViewKind? {
        ViewKind.allCases.filter { $0 != .deleted }.first { kind in
            sections(kind, tasks: tasks, markedDoneFromInProgress: kept, keptInPlace: keptInPlace, now: now, calendar: cal)
                .contains { !ids.isDisjoint(with: $0.ids) }
        }
    }

    /// The date a task added in this view gets, so it stays in the view
    /// (PLAN 3.4): Today today, Upcoming tomorrow (its first day; DECISIONS
    /// M4.5). Inbox and Anytime have none; Done, All and Recently Deleted add
    /// to the Inbox.
    public static func newTaskDue(_ kind: ViewKind, now: Date, calendar cal: Calendar) -> Date? {
        switch kind {
        case .inbox, .anytime, .done, .all, .deleted: nil
        case .today: cal.startOfDay(for: now)
        case .upcoming: tomorrow(now: now, calendar: cal)
        }
    }

    /// The toolbar subtitle: "Thu 10 Dec", "From tomorrow", "3 completed".
    public static func subtitle(_ kind: ViewKind, doneCount: Int, now: Date, calendar cal: Calendar) -> String {
        switch kind {
        case .inbox: "Not sorted yet"
        case .anytime: "No date"
        case .all: "Every open task"
        case .today: DateRules.format(now, "EEE d MMM", cal)
        case .upcoming: "From tomorrow"
        case .done: "\(doneCount) completed"
        case .deleted: "Deleted after \(RecentlyDeleted.days) days"
        }
    }
}
