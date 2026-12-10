import Foundation
import Testing
@testable import DootCore

/// PLAN 6's table, row by row, plus the edges. "Today" is Thursday
/// 10 December 2026 unless a test says otherwise; none depends on the real
/// clock (the parser takes `now`).
@MainActor @Suite struct DateParserTests {
    let cal = calendar()
    var thu: Date { cal.at(2026, 12, 10, 9) }

    func day(_ text: String, now: Date? = nil, in c: Calendar? = nil, mode: DateParser.Mode = .title) -> String? {
        DateParser.parse(text, now: now ?? thu, calendar: c ?? cal, mode: mode)?.day.description
    }

    func phrase(_ text: String) -> String? { DateParser.parse(text, now: thu, calendar: cal)?.phrase }

    /// PLAN 6, rows the detector finds ("Yes"), plus the task's "dec 24" and "fri 3pm".
    @Test(arguments: [
        ("tomorrow", "2026-12-11"),
        ("today", "2026-12-10"),
        ("fri", "2026-12-11"),
        ("friday", "2026-12-11"),
        ("next fri", "2026-12-18"),
        ("mon 9am", "2026-12-14"),
        ("dec 20", "2026-12-20"),
        ("12/25", "2026-12-25"),
        ("in 3 days", "2026-12-13"),
        ("dec 24", "2026-12-24"),
        ("fri 3pm", "2026-12-11"),
    ])
    func detectorRows(text: String, expected: String) {
        #expect(day(text, mode: .dateOnly) == expected)
        // In a title, a number with a slash is not a date (decided 2026-12-10).
        if text.contains("/") { #expect(day(text) == nil) } else {
            #expect(day(text) == expected)
            #expect(phrase(text) == text)
        }
    }

    /// PLAN 6, rows the detector misses, handled by the pre-pass: next week is
    /// the first day of next week (Monday weeks), next month the 1st.
    @Test func prePassRows() {
        #expect(day("next week") == "2026-12-14")
        #expect(day("next month") == "2027-01-01")
        #expect(day("weekend") == "2026-12-12")
        #expect(day("this weekend") == "2026-12-12")
        #expect(day("next weekend") == "2026-12-19")
        #expect(phrase("Plan the party next weekend") == "next weekend")
        // With Sunday weeks, next week starts on Sunday 13.
        #expect(day("next week", in: calendar(firstWeekday: 1)) == "2026-12-13")
    }

    /// PLAN 6, rows correctly ignored, and "eow", which nothing handles.
    @Test(arguments: ["may deploy the thing", "read sat report", "eow", "wed photos", "Buy milk", ""])
    func ignored(text: String) {
        #expect(DateParser.parse(text, now: thu, calendar: cal) == nil)
    }

    /// The detector skips "mon", "tue" and "wed"; the pre-pass takes them as
    /// the last word, rolling forward like the detector's weekdays.
    @Test func shortWeekdaysAsTheLastWord() {
        #expect(day("Call the bank mon") == "2026-12-14")
        #expect(day("standup tue.") == "2026-12-15")
        #expect(phrase("standup tue.") == "tue")
        #expect(day("standup tues") == "2026-12-15")
        #expect(day("Review wed") == "2026-12-16")
        // On a Wednesday, "wed" is next week's.
        #expect(day("Review wed", now: cal.at(2026, 12, 16, 9)) == "2026-12-23")
    }

    /// A weekday name that is today or already past this week rolls forward.
    @Test func pastWeekdaysRollForward() {
        let fri = cal.at(2026, 12, 11, 9)
        #expect(day("thu", now: fri) == "2026-12-17")
        #expect(day("fri", now: fri) == "2026-12-18")
        #expect(day("next fri", now: fri) == "2026-12-18")
        #expect(day("thu") == "2026-12-17")
        #expect(day("monday", now: fri) == "2026-12-14")
    }

    /// 31 December, 23:00: every phrase lands in 2027.
    @Test func yearRollover() {
        let eve = cal.at(2026, 12, 31, 23)
        #expect(day("tomorrow", now: eve) == "2027-01-01")
        #expect(day("fri", now: eve) == "2027-01-01")
        #expect(day("next fri", now: eve) == "2027-01-08")
        #expect(day("jan 3", now: eve) == "2027-01-03")
        #expect(day("next week", now: eve) == "2027-01-04")
        #expect(day("next month", now: eve) == "2027-01-01")
        // A month and day already past means next year's.
        #expect(day("dec 24", now: eve) == "2027-12-24")
        #expect(day("dec 9") == "2027-12-09")
        // A typed year, or a phrase that looks back, is kept (it is overdue).
        // In a title, looking back is not a date at all.
        #expect(day("dec 24 2025") == "2025-12-24")
        #expect(day("yesterday", mode: .dateOnly) == "2026-12-09")
        #expect(day("last tue", mode: .dateOnly) == "2026-12-01")
        #expect(day("yesterday") == nil)
    }

    @Test func leapDayRollsToTheLastDayOfFebruary() {
        #expect(CalendarDay(year: 2027, month: 2, day: 29).valid(in: cal) == CalendarDay(year: 2027, month: 2, day: 28))
        #expect(CalendarDay(year: 2028, month: 2, day: 29).valid(in: cal) == CalendarDay(year: 2028, month: 2, day: 29))
    }

    /// The day is read in the calendar's time zone, not the Mac's. 20:00 UTC
    /// on 10 December is already the 11th in Kuala Lumpur.
    @Test func timeZoneOfTheCalendar() {
        let instant = cal.at(2026, 12, 11, 4) // 20:00 UTC on the 10th
        #expect(day("tomorrow", now: instant) == "2026-12-12")
        #expect(day("tomorrow", now: instant, in: calendar("Pacific/Honolulu")) == "2026-12-11")
    }

    /// PLAN 6: the last date match wins.
    @Test func lastMatchWins() {
        #expect(phrase("call bob tomorrow about friday") == "friday")
        #expect(phrase("Ship by dec 24 then fri") == "fri")
        #expect(phrase("next fri next week") == "next week")
        // One phrase, not "monday" then "next week".
        #expect(phrase("monday next week") == "monday next week")
    }

    /// A word in the middle of a title is still a date (PLAN 6: the last match
    /// leaves the title); ⌫ in the panel puts it back. Removed phrases are skipped.
    @Test func wordInTheMiddleOfATitle() {
        let m = DateParser.parse("Friday standup notes", now: thu, calendar: cal)
        #expect(m?.phrase == "Friday")
        #expect(m?.day.description == "2026-12-11")
        #expect(DateParser.title("Friday standup notes", removing: m) == "standup notes")
        #expect(DateParser.parse("Read the Friday report", now: thu, calendar: cal, ignoring: [NSRange(location: 9, length: 6)]) == nil)
        // An earlier phrase takes over when the last one was removed.
        #expect(DateParser.parse("call bob tomorrow about friday", now: thu, calendar: cal, ignoring: [NSRange(location: 24, length: 6)])?.phrase == "tomorrow")
    }

    @Test func titleWithoutThePhrase() {
        func title(_ t: String) -> String? { DateParser.title(t, removing: DateParser.parse(t, now: thu, calendar: cal)) }
        #expect(title("ENG-482 Fix webhook retry fri 3pm") == "ENG-482 Fix webhook retry")
        #expect(title("Send invoice by friday") == "Send invoice")
        #expect(title("Call mum on monday please") == "Call mum please")
        #expect(title("Pay rent due next week") == "Pay rent")
        #expect(title("Read the Friday report") == "Read the report")
        #expect(title("Book flights") == "Book flights")
        // Only the phrase typed: it stays as the title.
        #expect(title("tomorrow") == "tomorrow")
        #expect(title("  ") == nil)
    }

    @Test func chipText() {
        #expect(DateParser.chipText(CalendarDay(year: 2026, month: 12, day: 11), now: thu, calendar: cal) == "Fri 11 Dec")
        #expect(DateParser.chipText(CalendarDay(year: 2027, month: 1, day: 8), now: thu, calendar: cal) == "Fri 8 Jan")
        #expect(DateParser.chipText(CalendarDay(year: 2027, month: 12, day: 9), now: thu, calendar: cal) == "Thu, 9 Dec 2027")
        #expect(DateParser.chipText(CalendarDay(year: 2025, month: 12, day: 24), now: thu, calendar: cal) == "Wed, 24 Dec 2025")
    }
}

@MainActor @Suite struct DateParserEdgeTests {
    let cal = calendar()
    var thu: Date { cal.at(2026, 12, 10, 9) }

    func parse(_ text: String, ignoring: [NSRange] = [], mode: DateParser.Mode = .title) -> DateParser.Match? {
        DateParser.parse(text, now: thu, calendar: cal, mode: mode, ignoring: ignoring)
    }

    /// A removed phrase stays removed when typing on makes it longer, and
    /// does not block the same word elsewhere (review M4, should-fix 5).
    @Test func removedPhrasesByRange() {
        let fri = NSRange(location: 5, length: 3) // "Call fri"
        #expect(parse("Call fri 3pm", ignoring: fri.list) == nil)
        #expect(parse("Call friday", ignoring: fri.list) == nil)
        #expect(parse("Call fri tomorrow", ignoring: fri.list)?.phrase == "tomorrow")
        let friday = NSRange(location: 9, length: 6) // "Read the Friday report"
        #expect(parse("Read the Friday report by next friday", ignoring: friday.list)?.phrase == "next friday")
    }

    /// Ignored ranges follow the text as it is edited.
    @Test func shiftingRanges() {
        let r = [NSRange(location: 5, length: 3)] // "fri" in "Call fri now"
        #expect(DateParser.shift(r, from: "Call fri now", to: "Call fri 3pm now") == r)
        #expect(DateParser.shift(r, from: "Call fri", to: "Call fri 3pm") == r)
        #expect(DateParser.shift(r, from: "Call fri", to: "Do: Call fri") == [NSRange(location: 9, length: 3)])
        #expect(DateParser.shift(r, from: "Call fri", to: "Call fiveri") == [NSRange(location: 5, length: 6)])
        #expect(DateParser.shift(r, from: "Call fri", to: "Call ") == [])
    }

    /// PLAN 6: only typed text is read. The pasted part is what differs, and
    /// it is ignored by range, so a weekday pasted in a title does not stop
    /// the same weekday being typed as the deadline (review M4, should-fix 5).
    @Test func pasted() {
        #expect(DateParser.pastedRange(before: "", after: "Notes from dec 24") == NSRange(location: 0, length: 17))
        #expect(DateParser.pastedRange(before: "Call  later", after: "Call Bob tomorrow later") == NSRange(location: 5, length: 12))
        #expect(DateParser.pastedRange(before: "Read XYZ fri", after: "Read tomorrow fri") == NSRange(location: 5, length: 8))
        let text = "Fix Friday deploy script fri"
        let pasted = DateParser.pastedRange(before: "", after: "Fix Friday deploy script")
        #expect(parse(text, ignoring: [pasted])?.phrase == "fri")
        #expect(parse("Fix Friday deploy script", ignoring: [pasted]) == nil)
    }

    /// Decided 2026-12-10 (review M4): in a title these stay words.
    @Test(arguments: [
        "24/7 support rota", "PR 12/25 fix flaky test", "Pay 1/2 of rent", "Re: Invoice 2026-11-30 overdue",
        "yesterday's standup notes", "Notes from last tue", "next week's sprint goals", "Friday's demo",
        "Call mum at 3pm", "Standup 9am", "Flight MH370 9:15", "Lunch at noon",
        "Mon ami booking", "Tue standup notes",
    ])
    func notDatesInATitle(text: String) {
        #expect(parse(text) == nil)
        #expect(DateParser.title(text, removing: parse(text)) == text)
    }

    /// A date with a time still reads, and the time leaves the title with it.
    @Test func dateWithTime() {
        let m = parse("Call mum fri at 3pm")
        #expect(m?.day.description == "2026-12-11")
        #expect(DateParser.title("Call mum fri at 3pm", removing: m) == "Call mum")
    }

    /// The popover's field reads what a title does not.
    @Test func popoverReadsMore() {
        #expect(parse("sat", mode: .dateOnly)?.day.description == "2026-12-12")
        #expect(parse("sun", mode: .dateOnly)?.day.description == "2026-12-13")
        #expect(parse("mon 9am", mode: .dateOnly)?.day.description == "2026-12-14")
        #expect(parse("12/25", mode: .dateOnly)?.day.description == "2026-12-25")
        #expect(parse("3pm", mode: .dateOnly)?.day.description == "2026-12-10")
        #expect(parse("read sat report") == nil)
    }

    /// Review M4, should-fix 6: Saturday is "weekend" on a Saturday.
    @Test func weekendOnASaturday() {
        #expect(DateParser.parse("weekend", now: cal.at(2026, 12, 12, 9), calendar: cal)?.day.description == "2026-12-12")
        #expect(DateParser.parse("weekend", now: cal.at(2026, 12, 13, 9), calendar: cal)?.day.description == "2026-12-19")
    }

    /// Review M4, should-fix 6: the detector gets the calendar's zone. Just
    /// after midnight on Kiritimati (UTC+14) it is still the 10th in most
    /// places; "tomorrow" there is the 12th.
    @Test func referenceTimeZone() {
        let kiri = calendar("Pacific/Kiritimati")
        #expect(DateParser.parse("tomorrow", now: kiri.at(2026, 12, 11, 0) + 1800, calendar: kiri)?.day.description == "2026-12-12")
        let pago = calendar("Pacific/Pago_Pago") // UTC-11
        #expect(DateParser.parse("tomorrow", now: pago.at(2026, 12, 10, 23) + 1800, calendar: pago)?.day.description == "2026-12-11")
    }
}

extension NSRange { var list: [NSRange] { [self] } }

/// User feedback (2026-12-10): a slash date with a four-digit year, ordinals
/// and "next year". Today is Thursday 10 December 2026.
@MainActor @Suite struct DateParserYearAndOrdinalTests {
    let cal = calendar()
    var thu: Date { cal.at(2026, 12, 10, 9) }

    func saved(_ text: String) -> (title: String?, due: String?) {
        let m = DateParser.parse(text, now: thu, calendar: cal)
        return (DateParser.title(text, removing: m), m?.day.description)
    }

    @Test(arguments: [
        ("fasdfasdf on 25/12/2026", "fasdfasdf", "2026-12-25"),
        ("Pay rent by 12/25/2026", "Pay rent", "2026-12-25"),
        ("Do something on 1st of January next year", "Do something", "2027-01-01"),
        ("Party jan 1st", "Party", "2027-01-01"),
        ("renew 3rd of march", "renew", "2027-03-03"),
        ("Book flights dec 24 next year", "Book flights", "2027-12-24"),
        ("call on the 3rd", "call", "2027-01-03"),
        ("call on the 15th", "call", "2026-12-15"),
        ("pay on the 10th", "pay", "2026-12-10"),
    ])
    func readAndStripped(text: String, title: String, due: String) {
        let s = saved(text)
        #expect(s.title == title)
        #expect(s.due == due)
    }

    /// Short slash forms and other numeric dates stay as M4 decided.
    @Test(arguments: ["24/7 support rota", "PR 12/25 fix flaky test", "Pay 1/2 of rent", "Re: Invoice 2026-11-30 overdue",
                      "Read the 3rd chapter", "the 23rd", "pay 25.12.2026"])
    func shortFormsStayInTitle(text: String) {
        #expect(saved(text).due == nil)
        #expect(saved(text).title == CaptureRules.title(text))
    }

    @Test func popoverReadsTheOrdinalWithoutOn() {
        #expect(DateParser.parse("the 3rd", now: thu, calendar: cal, mode: .dateOnly)?.day.description == "2027-01-03")
    }
}
