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
        let tomorrow = ViewRules.tomorrow(now: now, calendar: cal)
        let nextWeek = ViewRules.period(.weekOfYear, offset: 1, now: now, calendar: cal).start
        let nextMonth = ViewRules.period(.month, offset: 1, now: now, calendar: cal).start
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
    /// dates show only where `headerSaysDate` is false, as `rowDate` gives
    /// them. In the Today view (`inToday`) a date of today goes without
    /// saying, and an undated row (In progress) says "No date".
    public static func dueText(_ due: Date?, status: Status, headerSaysDate: Bool, inToday: Bool = false,
                               now: Date, calendar cal: Calendar) -> (text: String, overdue: Bool)? {
        guard let due else { return inToday && !headerSaysDate ? ("No date", false) : nil }
        let d = days(from: due, to: now, calendar: cal)
        if d > 0, status != .done { return ("\(d)d late", true) }
        if headerSaysDate || (inToday && d == 0) { return nil }
        return (d == 0 ? "Today" : rowDate(due, now: now, calendar: cal), false)
    }

    /// A date on a row (canvas, "Proposal (Q19)" frames): the weekday in the
    /// current week ("Fri"), the weekday and day in the current month
    /// ("Mon 14"), then the month ("Mon 4 Jan"), and the year when the date
    /// is past or 11 months or more away, as the capture chip does. The short
    /// forms are for today on; a past date (a Done overdue row) always says
    /// its month, so "Tue" never reads as a day to come.
    public static func rowDate(_ due: Date, now: Date, calendar cal: Calendar) -> String {
        let today = cal.startOfDay(for: now)
        if due >= today, cal.isDate(due, equalTo: today, toGranularity: .weekOfYear) { return format(due, "EEE", cal) }
        if due >= today, cal.isDate(due, equalTo: today, toGranularity: .month) { return format(due, "EEE d", cal) }
        let soon = due >= today && due < cal.date(byAdding: .month, value: 11, to: today)!
        return format(due, soon ? "EEE d MMM" : "EEE d MMM yyyy", cal)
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

    /// The due text a row shows in a view (nil in Done, which has none):
    /// under a Done day or Today header the header already says the date,
    /// except for a row `kept` in place there whose date is elsewhere.
    public static func rowDueText(_ due: Date?, status: Status, section: ListSection.Kind, view: ViewKind, now: Date,
                                  calendar cal: Calendar, kept: Bool = false, planned: Bool = false) -> (text: String, overdue: Bool)? {
        guard view != .done else { return nil }
        // Planned for today with no due date: says so (a due date wins).
        if planned, due == nil { return ("Planned", false) }
        // A planned task's own due date is not the header's: it shows (a
        // planned task due Friday says "Fri" in Today).
        let headerSaysDate = !kept && !(planned && due != nil) && {
            switch section {
            case .day, .today: true
            default: false
            }
        }()
        return dueText(due, status: status, headerSaysDate: headerSaysDate, inToday: view == .today, now: now, calendar: cal)
    }
}

public extension DateRules {
    /// The text at the right of a search result, which no header dates
    /// (RESEARCH Part 4, 2): the due text on every live row ("2d late",
    /// "Today", "Sat", "Mon 4 Jan"), "Inbox" for no date, "Anytime" once
    /// sorted out of it, and the completion day under Done ("Wed 9 Dec").
    static func searchRowText(_ due: Date?, status: Status, completedAt: Date?, section: ListSection.Kind,
                              leftInbox: Bool = false, planned: Bool = false, now: Date,
                              calendar cal: Calendar) -> (text: String, overdue: Bool)? {
        if section == .done {
            guard let completedAt else { return nil }
            let thisYear = cal.isDate(completedAt, equalTo: now, toGranularity: .year)
            return (format(completedAt, thisYear ? "EEE d MMM" : "EEE d MMM yyyy", cal), false)
        }
        guard due != nil else { return (planned ? "Planned" : leftInbox ? "Anytime" : "Inbox", false) }
        return dueText(due, status: status, headerSaysDate: false, now: now, calendar: cal)
    }
}

/// What VoiceOver reads for a closed row: "Call the bank, to do, due today,
/// has link"; "2d late" is said as "2 days late".
public enum RowLabel {
    /// `completed`: `due` is the completion day (a Done search result).
    /// `daysLeft`: a row in Recently Deleted, which says that instead of a date.
    /// `added`: the task's age, last ("added 3 weeks ago", `TaskAge`).
    public static func text(title: String, status: Status, due: String?, hasLink: Bool, hasNote: Bool = false,
                            completed: Bool = false, daysLeft: Int? = nil, added: String? = nil) -> String {
        let word = switch status {
        case .done: "done"
        case .inProgress: "in progress"
        case .todo: "to do"
        }
        let dueLabel = daysLeft.map { ", deleted, \(RecentlyDeleted.daysLeftText($0)) left" } ?? due.map { d in
            completed ? ", completed \(d)" : d == "Inbox" ? ", in Inbox" : d == "Anytime" ? ", in Anytime" :
                d == "Planned" ? ", planned for today" : d.hasSuffix("d late") ? ", \(d.replacingOccurrences(of: "d late", with: " days late"))"
                : d == "No date" ? ", no date" : ", due \(d.lowercased())"
        } ?? ""
        return "\(title), \(word)\(dueLabel)\(hasNote ? ", has note" : "")\(hasLink ? ", has link" : "")\(added.map { ", \($0)" } ?? "")"
    }
}
