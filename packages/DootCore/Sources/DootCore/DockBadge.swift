import Foundation

/// The number on Doot's Dock icon (user request, 2026-12-15): open tasks due
/// today or earlier, the ones that need doing now. Dates only: an In
/// progress task with no date or a later one is not counted, though it
/// shows in Today. Never Done or deleted ones.
public enum DockBadge {
    public static func count(_ tasks: [TaskRecord], now: Date, calendar: Calendar) -> Int {
        let today = CalendarDay(now, calendar: calendar)
        return tasks.count { t in
            guard !t.isDeleted, t.status != .done, let due = t.due else { return false }
            return due <= today
        }
    }

    /// The badge's text: none at 0 or with Settings' switch off.
    public static func label(count: Int, enabled: Bool) -> String? {
        enabled && count > 0 ? "\(count)" : nil
    }
}
