import Foundation
import Testing
@testable import DootCore

/// The once-a-day alert about tasks due today (DECISIONS 2026-12-16).
@Suite struct DueAlertTests {
    let cal = calendar()
    let today = CalendarDay(year: 2026, month: 12, day: 16)
    let yesterday = CalendarDay(year: 2026, month: 12, day: 15)
    let tomorrow = CalendarDay(year: 2026, month: 12, day: 17)

    func task(_ title: String, _ due: CalendarDay?, _ status: Status = .todo, hour: Int = 9, deleted: Bool = false,
              planned: CalendarDay? = nil) -> TaskRecord {
        TaskRecord(title: title, status: status, due: due, createdAt: cal.at(2026, 12, 1, hour),
                   deletedAt: deleted ? cal.at(2026, 12, 9, 9) : nil, plannedDay: planned)
    }

    @Test func alertsOncePerDay() {
        let tasks = [task("t", today)]
        #expect(DueAlert.next(tasks, today: today, lastAlert: nil) != nil)
        #expect(DueAlert.next(tasks, today: today, lastAlert: yesterday) != nil)
        #expect(DueAlert.next(tasks, today: today, lastAlert: today) == nil)
    }

    /// Flying west moves the day back: what was said is not said again.
    @Test func aDayGoneBackIsQuiet() {
        #expect(DueAlert.next([task("t", today)], today: today, lastAlert: tomorrow) == nil)
    }

    @Test func onlyOpenTasksDueToday() {
        let others = [task("t", yesterday), task("t", tomorrow), task("t", nil), task("t", nil, .inProgress), task("t", today, .done),
                      task("t", today, deleted: true), task("t", nil, planned: today)]
        #expect(DueAlert.next(others, today: today, lastAlert: nil) == nil)
        #expect(DueAlert.next(others + [task("t", today), task("t", today, .inProgress)], today: today, lastAlert: nil)?.title
            == "2 tasks due today")
    }

    @Test func namesInManualOrder() {
        var last = task("Moved first", today, hour: 12)
        last.sortIndex = 0
        #expect(DueAlert.next([task("A", today), last], today: today, lastAlert: nil)?.body == "Moved first, A")
    }

    @Test func text() {
        #expect(DueAlert.next([task("Call the bank", today)], today: today, lastAlert: nil)
            == DueAlert(title: "1 task due today", body: "Call the bank"))
        #expect(DueAlert.next([task("", today)], today: today, lastAlert: nil)?.body == "Untitled")
        let five = ["A", "B", "C", "D", "E"].enumerated().map { task($1, today, hour: $0) }
        #expect(DueAlert.next(Array(five.prefix(3)).reversed(), today: today, lastAlert: nil)?.body == "A, B, C")
        #expect(DueAlert.next(five, today: today, lastAlert: nil)
            == DueAlert(title: "5 tasks due today", body: "A, B, C and 2 more"))
    }
}
