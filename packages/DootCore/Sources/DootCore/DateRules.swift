import Foundation

/// Due dates: how they are stored, set from a preset, and shown.
/// A due date is date-only: the start of the day in the user's calendar.
public enum DateRules {
    /// A date pattern ("EEE d MMM") in the calendar's time zone and locale.
    public static func format(_ date: Date, _ pattern: String, _ cal: Calendar) -> String {
        let f = DateFormatter()
        f.calendar = cal
        f.timeZone = cal.timeZone
        f.locale = cal.locale ?? Locale(identifier: "en_GB")
        f.setLocalizedDateFormatFromTemplate(pattern)
        return f.string(from: date)
    }

    /// Whole days from the start of `due`'s day to the start of `now`'s day.
    /// Counted by day number, not by elapsed time, so a 23- or 25-hour day
    /// (or one with no midnight) still counts as one.
    public static func days(from due: Date, to now: Date, calendar cal: Calendar) -> Int {
        // The two calendar days, re-read in UTC where every day is 24 hours.
        // (`ordinality(of: .day, in: .era)` was tried and is off by one
        // between some dates.)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        func day(_ d: Date) -> Date { utc.date(from: cal.dateComponents([.year, .month, .day], from: d))! }
        return utc.dateComponents([.day], from: day(due), to: day(now)).day!
    }

    /// The date popover's presets, in order (PLAN 8.1): name, the date it
    /// sets (nil clears it), and the short date shown beside the name.
    public struct Preset: Equatable, Sendable {
        public var name: String
        public var date: Date?
        public var hint: String
    }

    public static func presets(now: Date, calendar cal: Calendar) -> [Preset] {
        let today = cal.startOfDay(for: now)
        let tomorrow = ViewRules.interval(.today, now: now, calendar: cal)!.end
        let nextWeek = ViewRules.interval(.nextWeek, now: now, calendar: cal)!.start
        let nextMonth = ViewRules.interval(.nextMonth, now: now, calendar: cal)!.start
        let sameMonth = { cal.isDate($0, equalTo: today, toGranularity: .month) }
        return [
            Preset(name: "Today", date: today, hint: format(today, "EEE", cal)),
            Preset(name: "Tomorrow", date: tomorrow, hint: format(tomorrow, "EEE", cal)),
            Preset(name: "Next week", date: nextWeek, hint: format(nextWeek, sameMonth(nextWeek) ? "EEE d" : "EEE d MMM", cal)),
            Preset(name: "Next month", date: nextMonth, hint: format(nextMonth, "EEE d MMM", cal)),
            Preset(name: "No date", date: nil, hint: ""),
        ]
    }

    /// What the popover's field picks when the date parser reads nothing: the
    /// first preset whose name starts with the typed text ("tom" → Tomorrow,
    /// "no" → No date), case and surrounding spaces ignored. Blank text
    /// matches nothing.
    public static func presetIndex(matching text: String, in presets: [Preset]) -> Int? {
        let t = text.trimmingCharacters(in: .whitespaces).lowercased()
        guard !t.isEmpty else { return nil }
        return presets.firstIndex { $0.name.lowercased().hasPrefix(t) }
    }

    /// The due text on a row. Overdue is "2d late" (red, with a flag). Other
    /// dates show only where `headerSaysDate` is false: "Today", "Tomorrow",
    /// a weekday within the next six days, else "18 Dec". In the Today view
    /// (`inToday`) a date of today goes without saying.
    public static func dueText(_ due: Date?, status: Status, headerSaysDate: Bool, inToday: Bool = false,
                               now: Date, calendar cal: Calendar) -> (text: String, overdue: Bool)? {
        guard let due else { return nil }
        let d = days(from: due, to: now, calendar: cal)
        if d > 0, status != .done { return ("\(d)d late", true) }
        if headerSaysDate || (inToday && d == 0) { return nil }
        return (relative(due, now: now, calendar: cal), false)
    }

    /// "Today", "Tomorrow", "Yesterday", "Fri" within the coming week, else "Fri 18 Dec".
    public static func relative(_ due: Date, now: Date, calendar cal: Calendar) -> String {
        switch -days(from: due, to: now, calendar: cal) {
        case 0: "Today"
        case 1: "Tomorrow"
        case -1: "Yesterday"
        case 2...6: format(due, "EEE", cal)
        default: format(due, cal.isDate(due, equalTo: now, toGranularity: .year) ? "EEE d MMM" : "EEE d MMM yyyy", cal)
        }
    }

    /// A day header: the day number, and the weekday with "Today · " in front
    /// on today ("10", "Today · Thursday").
    public static func dayHeader(_ day: Date, now: Date, calendar cal: Calendar) -> (number: String, weekday: String) {
        let weekday = format(day, "EEEE", cal)
        return (format(day, "d", cal), cal.isDate(day, inSameDayAs: now) ? "Today · \(weekday)" : weekday)
    }
}
