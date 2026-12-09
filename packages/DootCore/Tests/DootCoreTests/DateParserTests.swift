import Foundation
import Testing
@testable import DootCore

/// PLAN 6's table, row by row, plus the edges. "Today" is Thursday
/// 10 December 2026 unless a test says otherwise; none depends on the real
/// clock (the parser takes `now`).
@MainActor @Suite struct DateParserTests {
    let cal = calendar()
    var thu: Date { cal.at(2026, 12, 10, 9) }

    func day(_ text: String, now: Date? = nil, in c: Calendar? = nil) -> String? {
        DateParser.parse(text, now: now ?? thu, calendar: c ?? cal)?.day.description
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
        #expect(day(text) == expected)
        #expect(phrase(text) == text)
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
        #expect(day("dec 24 2025") == "2025-12-24")
        #expect(day("yesterday") == "2026-12-09")
        #expect(day("last tue") == "2026-12-01")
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
        #expect(DateParser.parse("Read the Friday report", now: thu, calendar: cal, ignoring: ["friday"]) == nil)
        // An earlier phrase takes over when the last one was removed.
        #expect(DateParser.parse("call bob tomorrow about friday", now: thu, calendar: cal, ignoring: ["friday"])?.phrase == "tomorrow")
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

    /// A removed phrase stays removed when typing on makes it longer.
    @Test func removedPhraseStaysRemovedAsItGrows() {
        #expect(DateParser.parse("Call fri 3pm", now: thu, calendar: cal, ignoring: ["fri"]) == nil)
        #expect(DateParser.parse("Call friday", now: thu, calendar: cal, ignoring: ["fri"]) == nil)
        #expect(DateParser.parse("Call fri tomorrow", now: thu, calendar: cal, ignoring: ["fri"])?.phrase == "tomorrow")
    }

    /// PLAN 6: only typed text is read. The pasted part is what differs.
    @Test func pastedPhrases() {
        func pasted(_ before: String, _ after: String) -> Set<String> {
            DateParser.pastedPhrases(before: before, after: after, now: thu, calendar: cal)
        }
        #expect(pasted("", "Notes from dec 24") == ["from dec 24"])
        // Mid-text. The detector reads the pasted words and the typed "fri"
        // as one phrase, so the whole phrase is ignored.
        #expect(pasted("Read  fri", "Read Meeting next week fri") == ["next week fri"])
        #expect(pasted("Call  later", "Call Bob tomorrow later") == ["tomorrow"])
        // Pasted over a selection ("XYZ" replaced).
        #expect(pasted("Read XYZ fri", "Read tomorrow fri") == ["tomorrow"])
        #expect(pasted("Buy ", "Buy milk") == [])
        #expect(pasted("Ship fri", "Ship fri") == [])
    }

    /// A time alone means today (the detector's reading); the time leaves
    /// the title like any date phrase.
    @Test func timeAlone() {
        let m = DateParser.parse("Standup 9am", now: thu, calendar: cal)
        #expect(m?.day.description == "2026-12-10")
        #expect(DateParser.title("Standup 9am", removing: m) == "Standup")
        let n = DateParser.parse("Call mum at 3pm", now: thu, calendar: cal)
        #expect(n?.day.description == "2026-12-10")
        #expect(DateParser.title("Call mum at 3pm", removing: n) == "Call mum")
    }
}
