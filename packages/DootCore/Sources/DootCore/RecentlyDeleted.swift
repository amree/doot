import Foundation

/// Recently Deleted, as in Notes, Reminders and Photos: a deleted task waits
/// here with every field for 30 days, then is purged (on launch and when the
/// day changes). Recover puts it back in its home view; Delete Immediately
/// and Empty Recently Deleted are permanent, after a confirmation.
public enum RecentlyDeleted {
    /// How long a deleted task is kept.
    public static let days = 30

    /// Whole days left before the purge: 30 on the day it was deleted, 1 on
    /// its last day, 0 (or less, clamped) once it is due to go. Calendar days,
    /// so it ticks over at midnight as the purge does.
    public static func daysLeft(deletedAt: Date, now: Date, calendar cal: Calendar) -> Int {
        let gone = cal.dateComponents([.day], from: cal.startOfDay(for: deletedAt), to: cal.startOfDay(for: now)).day ?? 0
        // A deletion "after" now (the clock moved back) still shows 30.
        return min(days, max(0, days - gone))
    }

    /// At launch and on the system's day change: purge only on a calendar
    /// day later than the last purge, so a clock or time zone change, coming
    /// back to the app, or a clock moved back never purges twice in a day
    /// (review trash.md should-fix 1). A clock set ahead still changes the
    /// day and purges: the remaining risk (DECISIONS).
    public static func purgeDue(lastPurge: CalendarDay?, today: CalendarDay) -> Bool {
        lastPurge.map { today.rawValue > $0.rawValue } ?? true
    }

    /// "30 days", "1 day": the right side of a row in Recently Deleted.
    public static func daysLeftText(_ n: Int) -> String {
        n == 1 ? "1 day" : "\(n) days"
    }

    /// The deleted tasks whose 30 days are up.
    public static func expired(_ tasks: [TaskRecord], now: Date, calendar cal: Calendar) -> Set<UUID> {
        Set(tasks.filter { t in t.deletedAt.map { daysLeft(deletedAt: $0, now: now, calendar: cal) == 0 } ?? false }.map(\.id))
    }

    /// The view's order: last deleted first, as in Notes.
    static func order(_ tasks: [TaskInfo]) -> [TaskInfo] {
        tasks.sorted { ($0.deletedAt ?? .distantPast, $0.createdAt) > ($1.deletedAt ?? .distantPast, $1.createdAt) }
    }

    /// The confirmation before a permanent delete (HIG: confirm what cannot
    /// be undone). `title` is the task's when there is one.
    public struct Confirmation: Equatable, Sendable {
        public let message: String
        public let info: String
        public let button: String
    }

    /// Delete Immediately on `count` tasks.
    public static func deleteImmediately(count: Int, title: String?) -> Confirmation {
        let what = count == 1 ? title.map { "“\($0.isEmpty ? "Untitled" : $0)”" } ?? "this task" : "these \(count) tasks"
        return Confirmation(message: "Delete \(what) immediately?", info: "You can’t undo this action.", button: "Delete")
    }

    /// Empty Recently Deleted, naming the count.
    public static func empty(count: Int) -> Confirmation {
        Confirmation(message: "Permanently delete \(count == 1 ? "1 task" : "all \(count) tasks") in Recently Deleted?",
                     info: "You can’t undo this action.", button: "Empty")
    }
}
