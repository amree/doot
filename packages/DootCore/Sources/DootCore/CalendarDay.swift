import Foundation

/// A due date: a calendar day, not an instant. A task due 12 December is due
/// 12 December wherever you are (decided 2026-12-10). Stored as `rawValue`,
/// yyyymmdd, so it sorts and filters as an integer; turned into the start of
/// that day in the user's current calendar only where the view rules need a
/// `Date`.
public struct CalendarDay: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int, month: Int, day: Int

    public init(year: Int, month: Int, day: Int) {
        (self.year, self.month, self.day) = (year, month, day)
    }

    /// The day `date` falls on in `calendar` (its time zone).
    public init(_ date: Date, calendar: Calendar) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year!, month: c.month!, day: c.day!)
    }

    public init?(rawValue: Int) {
        let (y, m, d) = (rawValue / 10000, rawValue / 100 % 100, rawValue % 100)
        guard (1...12).contains(m), (1...31).contains(d) else { return nil }
        self.init(year: y, month: m, day: d)
    }

    public var rawValue: Int { year * 10000 + month * 100 + day }

    /// The start of this day in `calendar`'s time zone.
    public func start(in calendar: Calendar) -> Date {
        calendar.startOfDay(for: calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!)
    }

    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }

    public var description: String { String(format: "%04d-%02d-%02d", year, month, day) }
}
