import Foundation
import Testing
@testable import DootCore

/// The Dock badge: Today's sidebar count (user decision 2026-12-15).
@MainActor @Suite struct DockBadgeTests {
    let cal = calendar()

    func task(_ d: Int?, _ status: Status = .todo, deleted: Bool = false, month: Int = 12, year: Int = 2026) -> TaskRecord {
        TaskRecord(title: "t", status: status, due: d.map { CalendarDay(year: year, month: month, day: $0) },
                   createdAt: cal.at(2026, 12, 1, 9), deletedAt: deleted ? cal.at(2026, 12, 9, 9) : nil, leftInbox: true)
    }

    func count(_ tasks: [TaskRecord], now: Date? = nil, calendar: Calendar? = nil) -> Int {
        let state = ListState(today: now ?? cal.at(2026, 12, 10, 9), calendar: calendar ?? cal)
        return DockBadge.count(tasks, state: state)
    }

    @Test func isTodaysSidebarCount() {
        let tasks = [task(10), task(9), task(1), task(11), task(nil), task(nil, .inProgress), task(20, .inProgress),
                     task(10, .done), task(9, deleted: true), task(nil, .inProgress, deleted: true)]
        let state = ListState(today: cal.at(2026, 12, 10, 9), calendar: cal)
        #expect(DockBadge.count(tasks, state: state) == state.count(.today, tasks))
        #expect(DockBadge.count(tasks, state: state) == 5)
    }

    @Test func countsDueTodayAndOverdue() {
        #expect(count([]) == 0)
        #expect(count([task(10)]) == 1)
        #expect(count([task(10), task(9), task(1), task(11), task(nil)]) == 3)
    }

    @Test func inProgressCountsWhateverItsDate() {
        #expect(count([task(nil, .inProgress)]) == 1)
        #expect(count([task(20, .inProgress)]) == 1)
        #expect(count([task(8, .inProgress)]) == 1)
    }

    @Test func leavesOutDoneAndDeleted() {
        #expect(count([task(10, .done), task(nil, .done), task(9, deleted: true), task(nil, .inProgress, deleted: true)]) == 0)
    }

    @Test func overdueAcrossAMonthAndAYear() {
        let tasks = [task(31), task(30, month: 11), task(1, month: 1, year: 2027), task(2, month: 1, year: 2027)]
        #expect(count(tasks, now: cal.at(2027, 1, 1, 9)) == 3)
    }

    @Test func aNewDayMovesTomorrowIn() {
        let tasks = [task(10), task(11)]
        #expect(count(tasks, now: cal.at(2026, 12, 10, 23)) == 1)
        #expect(count(tasks, now: cal.at(2026, 12, 11, 0)) == 2)
    }

    /// Today is the calendar's: 01:00 on 10 Dec in Kuala Lumpur is still 9 Dec in Los Angeles.
    @Test func todayIsTheCalendarsDay() {
        let now = cal.at(2026, 12, 10, 1)
        #expect(count([task(10)], now: now, calendar: calendar("Asia/Kuala_Lumpur")) == 1)
        #expect(count([task(10)], now: now, calendar: calendar("America/Los_Angeles")) == 0)
    }

    @Test func labelHiddenAtZeroOrOff() {
        #expect(DockBadge.label(count: 0, enabled: true) == nil)
        #expect(DockBadge.label(count: 1, enabled: true) == "1")
        #expect(DockBadge.label(count: 42, enabled: true) == "42")
        #expect(DockBadge.label(count: 3, enabled: false) == nil)
    }
}
