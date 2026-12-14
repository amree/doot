import Foundation
import Testing
@testable import DootCore

/// The Dock badge (user request 2026-12-15): open tasks due today or overdue.
@Suite struct DockBadgeTests {
    let cal = calendar()

    func task(_ d: Int?, _ status: Status = .todo, deleted: Bool = false) -> TaskRecord {
        TaskRecord(title: "t", status: status, due: d.map { CalendarDay(year: 2026, month: 12, day: $0) },
                   createdAt: cal.at(2026, 12, 1, 9), deletedAt: deleted ? cal.at(2026, 12, 9, 9) : nil)
    }

    func count(_ tasks: [TaskRecord], hour: Int = 9) -> Int {
        DockBadge.count(tasks, now: cal.at(2026, 12, 10, hour), calendar: cal)
    }

    @Test func countsDueTodayAndOverdueOnly() {
        #expect(count([]) == 0)
        #expect(count([task(10)]) == 1)
        #expect(count([task(10), task(9), task(1), task(11), task(nil)]) == 3)
    }

    @Test func leavesOutDoneDeletedAndUndatedInProgress() {
        #expect(count([task(10, .done), task(9, deleted: true)]) == 0)
        // In progress counts by its date, not by being in Today.
        #expect(count([task(nil, .inProgress), task(12, .inProgress)]) == 0)
        #expect(count([task(10, .inProgress), task(8, .inProgress)]) == 2)
    }

    @Test func aNewDayMovesTomorrowIn() {
        let tasks = [task(10), task(11)]
        #expect(count(tasks, hour: 23) == 1)
        #expect(DockBadge.count(tasks, now: cal.at(2026, 12, 11, 0), calendar: cal) == 2)
    }

    @Test func labelHiddenAtZeroOrOff() {
        #expect(DockBadge.label(count: 0, enabled: true) == nil)
        #expect(DockBadge.label(count: 1, enabled: true) == "1")
        #expect(DockBadge.label(count: 42, enabled: true) == "42")
        #expect(DockBadge.label(count: 3, enabled: false) == nil)
    }
}
