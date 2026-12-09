import Foundation

/// The seven sidebar views, in sidebar order (PLAN 3.4). `⌘1`–`⌘7` follow it.
public enum ViewKind: String, CaseIterable, Hashable, Sendable {
    case inbox, today, thisWeek, nextWeek, thisMonth, nextMonth, done

    public var title: String {
        switch self {
        case .inbox: "Inbox"
        case .today: "Today"
        case .thisWeek: "This Week"
        case .nextWeek: "Next Week"
        case .thisMonth: "This Month"
        case .nextMonth: "Next Month"
        case .done: "Done"
        }
    }

    /// The view after (`by: 1`) or before (`by: -1`) this one, wrapping (`⌘}` / `⌘{`).
    public func next(by delta: Int) -> ViewKind {
        let all = Self.allCases
        let i = all.firstIndex(of: self)!
        return all[(i + delta + all.count) % all.count]
    }
}

/// The fields of a task the view rules read. The app maps its `TodoItem` to this.
public struct TaskInfo: Equatable, Sendable {
    public var id: UUID
    public var status: Status
    public var due: Date?
    public var createdAt: Date
    public var completedAt: Date?

    public init(id: UUID, status: Status, due: Date?, createdAt: Date, completedAt: Date?) {
        (self.id, self.status, self.due, self.createdAt, self.completedAt) = (id, status, due, createdAt, completedAt)
    }
}

/// One section of a list: its header and its rows, in order.
public struct ListSection: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// Inbox: one section with no header.
        case plain
        case inProgress, overdue, today
        /// Week, month and Done views: one section per day (start of day).
        case day(Date)
    }

    public var kind: Kind
    public var ids: [UUID]
}

/// Which tasks each view shows, how they are grouped, and the counts.
/// Every function takes `now` and the calendar, so tests pin both.
public enum ViewRules {
    /// The half-open range `[start, end)` of a time view; nil for Inbox and Done.
    /// Week boundaries follow the calendar's `firstWeekday`.
    public static func interval(_ kind: ViewKind, now: Date, calendar cal: Calendar) -> (start: Date, end: Date)? {
        let today = cal.startOfDay(for: now)
        // Every boundary goes through startOfDay: where a DST change skips
        // midnight (Santiago, September) the day starts at 01:00, and adding
        // a unit to that would carry the 01:00 into the next boundary.
        func range(_ unit: Calendar.Component, offset: Int) -> (Date, Date) {
            let start = cal.dateInterval(of: unit, for: today)!.start
            let s = cal.startOfDay(for: cal.date(byAdding: unit, value: offset, to: start)!)
            return (s, cal.startOfDay(for: cal.date(byAdding: unit, value: offset + 1, to: start)!))
        }
        switch kind {
        case .inbox, .done: return nil
        case .today: return range(.day, offset: 0)
        case .thisWeek: return range(.weekOfYear, offset: 0)
        case .nextWeek: return range(.weekOfYear, offset: 1)
        case .thisMonth: return range(.month, offset: 0)
        case .nextMonth: return range(.month, offset: 1)
        }
    }

    /// Overdue: not Done and due before today.
    public static func isOverdue(_ t: TaskInfo, now: Date, calendar cal: Calendar) -> Bool {
        guard t.status != .done, let due = t.due else { return false }
        return due < cal.startOfDay(for: now)
    }

    /// The sections of a view, top to bottom. A task appears at most once per
    /// view. Done tasks stay in place until the end of the day they were
    /// completed (PLAN 3.4); the Done view lists every completed task.
    /// `markedDoneFromInProgress`: tasks that went from In progress to Done
    /// today. They stay in Today's In progress section, where they were,
    /// rather than vanish from Today (review M2, must-fix 1).
    public static func sections(_ kind: ViewKind, tasks: [TaskInfo], markedDoneFromInProgress kept: Set<UUID> = [],
                                now: Date, calendar cal: Calendar) -> [ListSection] {
        let visible = tasks.filter {
            ListRules.isVisible(status: $0.status, completedAt: $0.completedAt, now: now, calendar: cal)
        }
        let byDue = { (ts: [TaskInfo]) in
            ts.sorted { ListRules.precedes(due: $0.due, createdAt: $0.createdAt, due: $1.due, createdAt: $1.createdAt) }
        }
        let today = cal.startOfDay(for: now)
        switch kind {
        case .inbox:
            let rows = byDue(visible.filter { $0.due == nil })
            return rows.isEmpty ? [] : [ListSection(kind: .plain, ids: rows.map(\.id))]
        case .done:
            let done = tasks.filter { $0.status == .done && $0.completedAt != nil }
                .sorted { $0.completedAt! > $1.completedAt! }
            return group(done, day: { cal.startOfDay(for: $0.completedAt!) })
        case .today:
            // In progress first, whatever its date; then overdue (Done ones
            // finished today stay there); then today's.
            let isInProgress = { (t: TaskInfo) in t.status == .inProgress || (t.status == .done && kept.contains(t.id)) }
            let inProgress = byDue(visible.filter(isInProgress))
            let rest = visible.filter { !isInProgress($0) }
            let overdue = byDue(rest.filter { $0.due.map { $0 < today } ?? false })
            let due = byDue(rest.filter { $0.due.map { cal.isDate($0, inSameDayAs: today) } ?? false })
            return [(ListSection.Kind.inProgress, inProgress), (.overdue, overdue), (.today, due)]
                .filter { !$0.1.isEmpty }
                .map { ListSection(kind: $0.0, ids: $0.1.map(\.id)) }
        case .thisWeek, .nextWeek, .thisMonth, .nextMonth:
            let (start, end) = interval(kind, now: now, calendar: cal)!
            let rows = byDue(visible.filter { $0.due.map { start <= $0 && $0 < end } ?? false })
            return group(rows, day: { cal.startOfDay(for: $0.due!) })
        }
    }

    /// Consecutive runs of the same day become one section each.
    private static func group(_ rows: [TaskInfo], day: (TaskInfo) -> Date) -> [ListSection] {
        var out: [ListSection] = []
        for t in rows {
            let d = day(t)
            if case .day(d) = out.last?.kind { out[out.count - 1].ids.append(t.id) }
            else { out.append(ListSection(kind: .day(d), ids: [t.id])) }
        }
        return out
    }

    /// The sidebar count: tasks in the view that are not Done. Today's is
    /// In progress plus overdue plus due today. Done has no count (nil).
    public static func count(_ kind: ViewKind, tasks: [TaskInfo], now: Date, calendar cal: Calendar) -> Int? {
        guard kind != .done else { return nil }
        let byID = Dictionary(tasks.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return sections(kind, tasks: tasks, now: now, calendar: cal)
            .flatMap(\.ids).filter { byID[$0]?.status != .done }.count
    }

    /// The first view, in sidebar order, that shows any of `ids`: where undo
    /// goes when what it restored is not in the current view (RESEARCH Part 3,
    /// 11). Nil when no view shows them (a date beyond next month).
    public static func view(showing ids: Set<UUID>, tasks: [TaskInfo], markedDoneFromInProgress kept: Set<UUID> = [],
                            now: Date, calendar cal: Calendar) -> ViewKind? {
        ViewKind.allCases.first { kind in
            sections(kind, tasks: tasks, markedDoneFromInProgress: kept, now: now, calendar: cal)
                .contains { !ids.isDisjoint(with: $0.ids) }
        }
    }

    /// The date a task added in this view gets, so it stays in the view
    /// (PLAN 3.4). Done adds to the Inbox, so nil.
    public static func newTaskDue(_ kind: ViewKind, now: Date, calendar cal: Calendar) -> Date? {
        let today = cal.startOfDay(for: now)
        switch kind {
        case .inbox, .done: return nil
        case .today, .thisWeek, .thisMonth: return today
        case .nextWeek, .nextMonth: return interval(kind, now: now, calendar: cal)!.start
        }
    }

    /// The toolbar subtitle: "Thu 10 Dec", "7 – 13 Dec", "December 2026", "3 completed".
    public static func subtitle(_ kind: ViewKind, doneCount: Int, now: Date, calendar cal: Calendar) -> String {
        switch kind {
        case .inbox: return "No date yet"
        case .done: return "\(doneCount) completed"
        case .today: return DateRules.format(now, "EEE d MMM", cal)
        case .thisWeek, .nextWeek:
            let (start, end) = interval(kind, now: now, calendar: cal)!
            let last = cal.date(byAdding: .day, value: -1, to: end)!
            let sameMonth = cal.isDate(start, equalTo: last, toGranularity: .month)
            return "\(DateRules.format(start, sameMonth ? "d" : "d MMM", cal)) – \(DateRules.format(last, "d MMM", cal))"
        case .thisMonth, .nextMonth:
            return DateRules.format(interval(kind, now: now, calendar: cal)!.start, "MMMM yyyy", cal)
        }
    }
}
