import Foundation
import Testing
@testable import DootCore

@Suite struct DateRulesTests {
    let cal = calendar()
    var now: Date { cal.at(2026, 12, 10, 9) }

    @Test func presetsMatchTheCanvasPopover() {
        let p = DateRules.presets(now: now, calendar: cal)
        #expect(p.map(\.name) == ["Today", "Tomorrow", "Next week", "Next month", "No date"])
        #expect(p.map(\.hint) == ["Thu", "Fri", "Mon 14", "Fri 1 Jan", ""])
        #expect(p.map(\.date) == [cal.at(2026, 12, 10), cal.at(2026, 12, 11), cal.at(2026, 12, 14), cal.at(2027, 1, 1), nil])
    }

    @Test func presetsAcrossAYear() {
        let p = DateRules.presets(now: cal.at(2026, 12, 31, 23), calendar: cal)
        #expect(p.map(\.date) == [cal.at(2026, 12, 31), cal.at(2027, 1, 1), cal.at(2027, 1, 4), cal.at(2027, 1, 1), nil])
        #expect(p[2].hint == "Mon 4 Jan")
    }

    /// Review M2, should-fix 6: Tomorrow is the next calendar day, not
    /// 24 hours on: New York's 1 November 2026 has 25 hours.
    @Test func tomorrowOnA25HourDay() {
        let ny = calendar("America/New_York")
        #expect(DateRules.presets(now: ny.at(2026, 11, 1, 9), calendar: ny)[1].date == ny.at(2026, 11, 2))
    }

    @Test func typedTextPicksAPreset() {
        let p = DateRules.presets(now: now, calendar: cal)
        #expect(DateRules.presetIndex(matching: "tom", in: p) == 1)
        #expect(DateRules.presetIndex(matching: " Next M ", in: p) == 3)
        #expect(DateRules.presetIndex(matching: "next", in: p) == 2)
        #expect(DateRules.presetIndex(matching: "no", in: p) == 4)
        #expect(DateRules.presetIndex(matching: "", in: p) == nil)
        #expect(DateRules.presetIndex(matching: "fri", in: p) == nil)
    }

    @Test func dueText() {
        let text = { (d: Int, m: Int, s: Status, header: Bool) in
            DateRules.dueText(cal.at(m == 1 ? 2027 : 2026, m, d), status: s, headerSaysDate: header, now: now, calendar: cal)
        }
        #expect(text(8, 12, .todo, true)! == ("2d late", true))
        #expect(text(9, 12, .inProgress, false)! == ("1d late", true))
        #expect(text(8, 12, .done, true) == nil)
        // A Done overdue row in Today's Overdue section: never "Tue" for a past day.
        #expect(text(8, 12, .done, false)?.text == "Tue, 8 Dec 2026")
        #expect(text(10, 12, .todo, true) == nil)
        #expect(text(10, 12, .todo, false)! == ("Today", false))
        // Upcoming rows (canvas, "Proposal (Q19): Upcoming"): the weekday this
        // week, then the day this month, then the month; never a weekday a
        // week or more away (should-fix 6).
        #expect(text(11, 12, .todo, false)! == ("Fri", false))
        #expect(text(13, 12, .todo, false)! == ("Sun", false))
        #expect(text(14, 12, .todo, false)! == ("Mon 14", false))
        #expect(text(17, 12, .todo, false)! == ("Thu 17", false))
        #expect(text(4, 1, .todo, false)! == ("Mon 4 Jan", false))
        #expect(DateRules.dueText(cal.at(2027, 3, 2), status: .todo, headerSaysDate: false, now: now, calendar: cal)! == ("Tue 2 Mar", false))
        // 11 months or more away, the year shows (as the capture chip).
        #expect(DateRules.dueText(cal.at(2027, 11, 10), status: .todo, headerSaysDate: false, now: now, calendar: cal)?.text == "Wed, 10 Nov 2027")  // the locale adds the comma with a year
        // Today's In progress section: today goes without saying, other dates
        // show, and an undated row says so (canvas, "Proposal (Q19): Today").
        #expect(DateRules.dueText(cal.at(2026, 12, 10), status: .inProgress, headerSaysDate: false, inToday: true, now: now, calendar: cal) == nil)
        #expect(DateRules.dueText(cal.at(2026, 12, 16), status: .inProgress, headerSaysDate: false, inToday: true, now: now, calendar: cal)! == ("Wed 16", false))
        #expect(DateRules.dueText(nil, status: .inProgress, headerSaysDate: false, inToday: true, now: now, calendar: cal)! == ("No date", false))
        #expect(DateRules.dueText(nil, status: .todo, headerSaysDate: false, now: now, calendar: cal) == nil)
    }

    @Test func dayHeaders() {
        #expect(DateRules.dayHeader(cal.at(2026, 12, 10), now: now, calendar: cal) == ("10", "Today · Thursday"))
        #expect(DateRules.dayHeader(cal.at(2026, 12, 14), now: now, calendar: cal) == ("14", "Monday"))
    }

    @Test func linkChip() {
        #expect(ListRules.linkChipLabel(URL(string: "https://3.basecamp.com/123/buckets/456/todos/789")) == "3.basecamp.com/…/todos/789")
        #expect(ListRules.linkChipLabel(URL(string: "https://linear.app/acme")) == "linear.app/acme")
        #expect(ListRules.linkChipLabel(URL(string: "https://www.github.com/")) == "github.com")
        #expect(ListRules.linkChipLabel(URL(string: "message:abc")) == "message:abc")
        #expect(ListRules.linkChipLabel(nil) == nil)
    }
}

/// Moved from the row view (refactor review should-fix 4).
@Suite struct RowTextTests {
    let cal = calendar()
    var now: Date { cal.at(2026, 12, 10, 9) }

    @Test func headerSaysTheDateUnderTodayAndDoneDays() {
        let today = cal.at(2026, 12, 10)
        #expect(DateRules.rowDueText(today, status: .todo, section: .today, view: .today, now: now, calendar: cal) == nil)
        #expect(DateRules.rowDueText(cal.at(2026, 12, 14), status: .inProgress, section: .inProgress, view: .today, now: now,
                                     calendar: cal)?.text == "Mon 14")
        #expect(DateRules.rowDueText(cal.at(2026, 12, 8), status: .todo, section: .overdue, view: .today, now: now,
                                     calendar: cal)! == ("2d late", true))
        #expect(DateRules.rowDueText(cal.at(2026, 12, 11), status: .todo, section: .upcoming(.thisWeek), view: .upcoming,
                                     now: now, calendar: cal)?.text == "Fri")
        #expect(DateRules.rowDueText(today, status: .done, section: .day(today), view: .done, now: now, calendar: cal) == nil)
    }

    @Test func voiceOverLabel() {
        #expect(RowLabel.text(title: "Call the bank", status: .todo, due: "Today", hasLink: true)
            == "Call the bank, to do, due today, has link")
        #expect(RowLabel.text(title: "Reply", status: .todo, due: "2d late", hasLink: false) == "Reply, to do, 2 days late")
        #expect(RowLabel.text(title: "ENG-482", status: .inProgress, due: "No date", hasLink: false) == "ENG-482, in progress, no date")
        #expect(RowLabel.text(title: "Book dentist", status: .done, due: nil, hasLink: false) == "Book dentist, done")
    }
}
