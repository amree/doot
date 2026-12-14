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
    }

    @Test func voiceOverReadsTheAgeLast() {
        #expect(RowLabel.text(title: "Call the bank", status: .todo, due: "Anytime", hasLink: true,
                              added: "added 3 weeks ago")
                == "Call the bank, to do, in Anytime, has link, added 3 weeks ago")
        #expect(RowLabel.text(title: "a", status: .todo, due: nil, hasLink: false) == "a, to do")
    }
}
