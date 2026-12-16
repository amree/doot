import Foundation

/// The alert about tasks due today (DECISIONS 2026-12-16): one a day, the
/// first time the Mac is opened, and no other that day.
public struct DueAlert: Equatable, Sendable {
    public let title: String
    public let body: String

    /// What to say now, or nil: already said today, or nothing is due. Only
    /// open tasks due today, not overdue, planned or undated In progress ones.
    /// The caller keeps `today` as `lastAlert` once the alert is delivered, so
    /// a check with nothing due leaves the day's alert unused. A day before
    /// `lastAlert` (a flight west) is quiet too.
    public static func next(_ tasks: [TaskRecord], today: CalendarDay, lastAlert: CalendarDay?) -> DueAlert? {
        if let lastAlert, today <= lastAlert { return nil }
        let due = tasks.filter { $0.due == today && $0.status != .done && $0.deletedAt == nil }
            .sorted {
                // By hand-made place, else by creation time, as in the lists.
                ListRules.orderKey(sortIndex: $0.sortIndex, createdAt: $0.createdAt)
                    < ListRules.orderKey(sortIndex: $1.sortIndex, createdAt: $1.createdAt)
            }
        guard !due.isEmpty else { return nil }
        let named = due.prefix(3).map { $0.title.isEmpty ? "Untitled" : $0.title }.joined(separator: ", ")
        return DueAlert(title: due.count == 1 ? "1 task due today" : "\(due.count) tasks due today",
                        body: due.count > 3 ? "\(named) and \(due.count - 3) more" : named)
    }
}
