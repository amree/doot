import Foundation

/// How long ago a task was added, on its row in Anytime and All (user
/// request, 2026-12-15): "3w", read as "added 3 weeks ago". Nothing for the
/// first week, so only tasks that have waited stand out.
public enum TaskAge {
    /// Whole weeks up to two months ("1w" … "8w"), then months ("2mo" …
    /// "11mo"), then years ("1y"). Counted in calendar days, as Recently
    /// Deleted's days left; nil under 7 days or with the clock moved back.
    /// A month is whole once the same day of the month comes round, so a
    /// task added on 29 Feb is "1y" on 1 Mar, not 28 Feb (Foundation's
    /// month difference clamps to the month's end and would say "1y" a day early).
    public static func text(createdAt: Date, now: Date, calendar cal: Calendar) -> (short: String, spoken: String)? {
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: createdAt), to: cal.startOfDay(for: now)).day ?? 0
        guard days >= 7 else { return nil }
        let (a, b) = (CalendarDay(createdAt, calendar: cal), CalendarDay(now, calendar: cal))
        let months = (b.year - a.year) * 12 + b.month - a.month - (b.day < a.day ? 1 : 0)
        let (n, unit, word) = months >= 12 ? (months / 12, "y", "year")
            : months >= 2 ? (months, "mo", "month")
            : (days / 7, "w", "week")
        return ("\(n)\(unit)", "added \(n) \(word)\(n == 1 ? "" : "s") ago")
    }

    /// Where it shows: open tasks in Anytime and All, not in search results
    /// (they say where a task lives instead), not on Done or deleted tasks.
    public static func shows(in view: ViewKind, searching: Bool, status: Status, deleted: Bool) -> Bool {
        (view == .anytime || view == .all) && !searching && status != .done && !deleted
    }
}
