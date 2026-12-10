import Foundation

/// The date popover's field and presets (PLAN 8.1, canvas "Date popover").
/// Typed text goes through the date parser ("next fri" → Fri 18 Dec) and
/// highlights the preset with that date; text the parser cannot read falls
/// back to the first preset whose name starts with it ("tom" → Tomorrow,
/// "no" → No date). `↓` and `↑` move through the presets, `↓` past the last
/// one moves into the calendar, Return picks. The view keeps focus and the
/// `NSDatePicker`.
@MainActor
public struct DatePopoverState {
    public let presets: [DateRules.Preset]
    /// The highlighted preset, moved by the arrows or by typing.
    public private(set) var highlight: Int?
    /// The day the typed text means, when no preset has it.
    public private(set) var parsed: Date?
    public let today: Date
    public let calendar: Calendar

    public init(today: Date, calendar: Calendar) {
        (self.today, self.calendar) = (today, calendar)
        presets = DateRules.presets(now: today, calendar: calendar)
    }

    /// The date shown at the right of the field.
    public var shown: Date? { highlight.map { presets[$0].date } ?? parsed }

    public mutating func type(_ text: String) {
        let day = DateParser.parse(text, now: today, calendar: calendar, mode: .dateOnly).map { $0.day.start(in: calendar) }
        highlight = day.map { d in presets.firstIndex { $0.date == d } } ?? DateRules.presetIndex(matching: text, in: presets)
        parsed = highlight == nil ? day : nil
    }

    /// `↓`. True when it moved past the last preset: focus goes to the calendar.
    public mutating func down() -> Bool {
        if let i = highlight, i == presets.count - 1 {
            highlight = nil
            return true
        }
        highlight = highlight.map { $0 + 1 } ?? 0
        return false
    }

    /// `↑` in the field: up one preset, from nothing to the last.
    public mutating func up() {
        highlight = highlight.map { max($0 - 1, 0) } ?? presets.count - 1
    }

    /// `↑` from the calendar's first week: back to the last preset.
    public mutating func backFromCalendar() {
        highlight = presets.count - 1
    }

    public enum Pick: Equatable, Sendable {
        /// Set this date (nil clears it) and close.
        case date(Date?)
        /// Nothing to pick: beep, stay open.
        case beep
    }

    /// Return in the field.
    public func submit() -> Pick {
        if let i = highlight { return .date(presets[i].date) }
        if let parsed { return .date(parsed) }
        return .beep
    }

    /// The calendar's day on open: the task's due day, else today.
    public nonisolated static func initialDay(due: Date?, today: Date, calendar: Calendar) -> Date {
        due ?? calendar.startOfDay(for: today)
    }

    /// `↑` leaves the calendar only from its first week.
    public nonisolated static func upLeavesCalendar(day: Date, calendar: Calendar) -> Bool {
        calendar.component(.weekOfMonth, from: day) == 1
    }

    /// A click on a day of the shown month picks at once. Arrow keys only
    /// move, and so does a click that changes the month (the month arrows, a
    /// grey day), so the popover stays open to pick in the new month.
    public nonisolated static func clickPicks(old: Date, new: Date, isClick: Bool, calendar: Calendar) -> Bool {
        isClick && calendar.isDate(old, equalTo: new, toGranularity: .month)
    }
}
