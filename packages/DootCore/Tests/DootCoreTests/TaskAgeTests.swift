import Foundation
import Testing
@testable import DootCore

/// A task's age on its row in Anytime and All (user request 2026-12-15).
@Suite struct TaskAgeTests {
    let cal = calendar()

    func age(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 9) -> (short: String, spoken: String)? {
        TaskAge.text(createdAt: cal.at(2026, 12, 10, 23), now: cal.at(y, m, d, h), calendar: cal)
    }

    @Test func nothingInTheFirstWeek() {
        #expect(age(2026, 12, 10) == nil)
        #expect(age(2026, 12, 16, 23) == nil)
        // Calendar days: just after midnight on the seventh day.
        #expect(age(2026, 12, 17, 0)! == ("1w", "added 1 week ago"))
        // The clock moved back past the creation.
        #expect(age(2026, 11, 1) == nil)
    }

    @Test func weeksThenMonthsThenYears() {
        #expect(age(2026, 12, 23)! == ("1w", "added 1 week ago"))
        #expect(age(2026, 12, 31)! == ("3w", "added 3 weeks ago"))
        #expect(age(2027, 2, 9)! == ("8w", "added 8 weeks ago"))
        #expect(age(2027, 2, 10)! == ("2mo", "added 2 months ago"))
        #expect(age(2027, 12, 9)! == ("11mo", "added 11 months ago"))
        #expect(age(2027, 12, 10)! == ("1y", "added 1 year ago"))
        #expect(age(2029, 6, 1)! == ("2y", "added 2 years ago"))
        #expect(age(2027, 6, 9)! == ("5mo", "added 5 months ago"))
        #expect(age(2027, 6, 10)! == ("6mo", "added 6 months ago"))
        #expect(age(2031, 12, 9)! == ("4y", "added 4 years ago"))
        #expect(age(2031, 12, 10)! == ("5y", "added 5 years ago"))
    }

    /// A month or year is whole once the same day of the month comes round;
    /// a day the month lacks (29 Feb, the 31st) comes round the day after.
    @Test func wholeMonthsAndYearsWaitForTheSameDay() {
        let leap = cal.at(2028, 2, 29, 9)
        let fromLeap = { (y: Int, m: Int, d: Int) in TaskAge.text(createdAt: leap, now: cal.at(y, m, d, 9), calendar: cal)!.short }
        #expect(fromLeap(2029, 2, 28) == "11mo")
        #expect(fromLeap(2029, 3, 1) == "1y")
        #expect(fromLeap(2032, 2, 29) == "4y")
        let jan31 = cal.at(2027, 1, 31, 9)
        let from31 = { (m: Int, d: Int) in TaskAge.text(createdAt: jan31, now: cal.at(2027, m, d, 9), calendar: cal)!.short }
        #expect(from31(3, 30) == "8w")
        #expect(from31(3, 31) == "2mo")
        #expect(from31(4, 30) == "2mo")
        #expect(from31(5, 1) == "3mo")
    }

    /// Calendar days across a clock change: London's 23-hour 28 Mar 2027.
    @Test func daylightSavingKeepsCalendarDays() {
        let london = calendar("Europe/London")
        let created = london.at(2027, 3, 24, 10)
        #expect(TaskAge.text(createdAt: created, now: london.at(2027, 3, 30, 23), calendar: london) == nil)
        #expect(TaskAge.text(createdAt: created, now: london.at(2027, 3, 31, 0), calendar: london)!.short == "1w")
    }

    @Test func showsOnOpenTasksInAnytimeAndAll() {
        #expect(TaskAge.shows(in: .anytime, searching: false, status: .todo, deleted: false))
        #expect(TaskAge.shows(in: .all, searching: false, status: .inProgress, deleted: false))
        for view in [ViewKind.inbox, .today, .upcoming, .done, .deleted] {
            #expect(!TaskAge.shows(in: view, searching: false, status: .todo, deleted: false))
        }
        #expect(!TaskAge.shows(in: .all, searching: true, status: .todo, deleted: false))
        #expect(!TaskAge.shows(in: .all, searching: false, status: .done, deleted: false))
        #expect(!TaskAge.shows(in: .anytime, searching: false, status: .todo, deleted: true))
        // Each flag hides it in both views.
        #expect(!TaskAge.shows(in: .anytime, searching: true, status: .todo, deleted: false))
        #expect(!TaskAge.shows(in: .anytime, searching: false, status: .done, deleted: false))
        #expect(!TaskAge.shows(in: .all, searching: false, status: .todo, deleted: true))
    }

    @Test func voiceOverReadsTheAgeLast() {
        #expect(RowLabel.text(title: "Call the bank", status: .todo, due: "Anytime", hasLink: true,
                              added: "added 3 weeks ago")
                == "Call the bank, to do, in Anytime, has link, added 3 weeks ago")
        #expect(RowLabel.text(title: "a", status: .todo, due: nil, hasLink: false) == "a, to do")
    }
}
