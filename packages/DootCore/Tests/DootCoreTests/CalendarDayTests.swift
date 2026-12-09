import Foundation
import Testing
@testable import DootCore

@Suite struct CalendarDayTests {
    @Test func rawValueRoundTripsAndSorts() {
        let d = CalendarDay(year: 2026, month: 12, day: 12)
        #expect(d.rawValue == 20261212)
        #expect(CalendarDay(rawValue: 20261212) == d)
        #expect(CalendarDay(rawValue: 20261300) == nil)
        #expect(CalendarDay(year: 2026, month: 12, day: 31) < CalendarDay(year: 2027, month: 1, day: 1))
        #expect(d.description == "2026-12-12")
    }

    /// Set in Kuala Lumpur, read in London: still due 12 December, still in
    /// Today on the 12th and not overdue (review M2, should-fix 5).
    @Test func aDueDayIsTheSameDayInAnotherTimeZone() {
        let kl = calendar("Asia/Kuala_Lumpur"), london = calendar("Europe/London")
        // 12 Dec 00:30 in Kuala Lumpur is still 11 Dec in London.
        let set = kl.at(2026, 12, 12, 0) + 1800
        let day = CalendarDay(set, calendar: kl)
        #expect(day == CalendarDay(year: 2026, month: 12, day: 12))
        let due = day.start(in: london)
        #expect(due == london.at(2026, 12, 12))
        let now = london.at(2026, 12, 12, 9)
        let t = TaskInfo(id: UUID(), status: .todo, due: due, createdAt: now, completedAt: nil)
        #expect(ViewRules.sections(.today, tasks: [t], now: now, calendar: london).map(\.kind) == [.today])
        #expect(!ViewRules.isOverdue(t, now: now, calendar: london))
        #expect(DateRules.dueText(due, status: .todo, headerSaysDate: false, now: now, calendar: london)! == ("Today", false))
        // The old rule (an instant at Kuala Lumpur midnight) read in London
        // fell on the 11th: what the day type prevents.
        #expect(CalendarDay(kl.at(2026, 12, 12), calendar: london) == CalendarDay(year: 2026, month: 12, day: 11))
    }

    @Test func startOfADayWithNoMidnight() {
        let santiago = calendar("America/Santiago")
        let start = CalendarDay(year: 2026, month: 9, day: 6).start(in: santiago)
        #expect(start == santiago.startOfDay(for: santiago.at(2026, 9, 6, 12)))
        #expect(santiago.component(.hour, from: start) == 1)
    }
}
