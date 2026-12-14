import Foundation

/// How long ago a task was added, on its row in Anytime and All (user
/// request, 2026-12-15): "3w", read as "added 3 weeks ago". Nothing for the
/// first week, so only tasks that have waited stand out.
public enum TaskAge {
    /// Whole weeks up to two months ("1w" … "8w"), then months ("2mo" …
    /// "11mo"), then years ("1y"). Counted in calendar days, as Recently
    /// Deleted's days left; nil under 7 days or with the clock moved back.
    public static func text(createdAt: Date, now: Date, calendar cal: Calendar) -> (short: String, spoken: String)? {
        let (from, to) = (cal.startOfDay(for: createdAt), cal.startOfDay(for: now))
        let days = cal.dateComponents([.day], from: from, to: to).day ?? 0
        guard days >= 7 else { return nil }
        let c = cal.dateComponents([.year, .month], from: from, to: to)
        let (n, unit, word) = if let y = c.year, y >= 1 { (y, "y", "year") }
            else if let m = c.month, m >= 2 { (m, "mo", "month") }
            else { (days / 7, "w", "week") }
        return ("\(n)\(unit)", "added \(n) \(word)\(n == 1 ? "" : "s") ago")
    }

    /// Where it shows: open tasks in Anytime and All, not in search results
    /// (they say where a task lives instead), not on Done or deleted tasks.
    public static func shows(in view: ViewKind, searching: Bool, status: Status, deleted: Bool) -> Bool {
        (view == .anytime || view == .all) && !searching && status != .done && !deleted
    }
}
