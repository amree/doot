import Foundation
import Testing
@testable import DootCore

/// A Gregorian calendar with a fixed zone, locale and first weekday, so the
/// tests never depend on the machine's settings.
func calendar(_ zone: String = "Asia/Kuala_Lumpur", firstWeekday: Int = 2) -> Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: zone)!
    c.locale = Locale(identifier: "en_GB")
    c.firstWeekday = firstWeekday
    return c
}

extension Calendar {
    func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) -> Date {
        date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }
}

@Suite struct ViewRulesTests {
    let cal = calendar()
    /// "Today" in the canvas: Thursday 10 December 2026, 9:00.
    var now: Date { cal.at(2026, 12, 10, 9) }

    func range(_ kind: ViewKind, _ now: Date? = nil, _ c: Calendar? = nil) -> (Date, Date)? {
        ViewRules.interval(kind, now: now ?? self.now, calendar: c ?? cal)
    }

    @Test func rangesForTheCanvasWeek() throws {
        #expect(try #require(range(.today)) == (cal.at(2026, 12, 10), cal.at(2026, 12, 11)))
        #expect(try #require(range(.thisWeek)) == (cal.at(2026, 12, 7), cal.at(2026, 12, 14)))
        #expect(try #require(range(.nextWeek)) == (cal.at(2026, 12, 14), cal.at(2026, 12, 21)))
        #expect(try #require(range(.thisMonth)) == (cal.at(2026, 12, 1), cal.at(2027, 1, 1)))
        #expect(try #require(range(.nextMonth)) == (cal.at(2027, 1, 1), cal.at(2027, 2, 1)))
        #expect(range(.inbox) == nil)
        #expect(range(.done) == nil)
    }

    @Test func weekStartFollowsFirstWeekday() throws {
        let sunday = calendar(firstWeekday: 1)
        let now = sunday.at(2026, 12, 10, 9)
        #expect(try #require(range(.thisWeek, now, sunday)) == (sunday.at(2026, 12, 6), sunday.at(2026, 12, 13)))
        // On the first weekday itself, the week starts that day.
        let mon = cal.at(2026, 12, 7, 0)
        #expect(try #require(range(.thisWeek, mon)) == (cal.at(2026, 12, 7), cal.at(2026, 12, 14)))
        // Sunday night is still the Monday week.
        let sun = cal.at(2026, 12, 13, 23)
        #expect(try #require(range(.thisWeek, sun)).0 == cal.at(2026, 12, 7))
    }

    @Test func yearRollover() throws {
        let nye = cal.at(2026, 12, 31, 22)
        // The week of Thu 31 Dec 2026 runs Mon 28 Dec to Sun 3 Jan.
        #expect(try #require(range(.thisWeek, nye)) == (cal.at(2026, 12, 28), cal.at(2027, 1, 4)))
        #expect(try #require(range(.nextWeek, nye)) == (cal.at(2027, 1, 4), cal.at(2027, 1, 11)))
        #expect(try #require(range(.nextMonth, nye)) == (cal.at(2027, 1, 1), cal.at(2027, 2, 1)))
        #expect(try #require(range(.today, nye)) == (cal.at(2026, 12, 31), cal.at(2027, 1, 1)))
        #expect(ViewRules.subtitle(.thisWeek, doneCount: 0, now: nye, calendar: cal) == "28 Dec – 3 Jan")
        #expect(ViewRules.subtitle(.nextMonth, doneCount: 0, now: nye, calendar: cal) == "January 2027")
    }

    @Test func monthEdges() throws {
        // 31 January: next month is February (28 days), not 3 March.
        let jan31 = cal.at(2027, 1, 31, 12)
        #expect(try #require(range(.nextMonth, jan31)) == (cal.at(2027, 2, 1), cal.at(2027, 3, 1)))
        // Leap year February.
        let feb = cal.at(2028, 2, 15)
        #expect(try #require(range(.thisMonth, feb)) == (cal.at(2028, 2, 1), cal.at(2028, 3, 1)))
        // Last second of the month is still this month; the next is not.
        let end = try #require(range(.thisMonth))
        let ids = (UUID(), UUID())
        let tasks = [
            TaskInfo(id: ids.0, status: .todo, due: cal.at(2026, 12, 31), createdAt: now, completedAt: nil),
            TaskInfo(id: ids.1, status: .todo, due: end.1, createdAt: now, completedAt: nil),
        ]
        #expect(ViewRules.sections(.thisMonth, tasks: tasks, now: now, calendar: cal).flatMap(\.ids) == [ids.0])
        #expect(ViewRules.sections(.nextMonth, tasks: tasks, now: now, calendar: cal).flatMap(\.ids) == [ids.1])
    }

    @Test func dstAtMidnight() throws {
        // America/Santiago: clocks went from 00:00 to 01:00 on 6 Sep 2026,
        // so that day has no midnight and is 23 hours long.
        let santiago = calendar("America/Santiago")
        let day = santiago.at(2026, 9, 6, 12)
        let today = try #require(range(.today, day, santiago))
        #expect(today.1.timeIntervalSince(today.0) == 23 * 3600)
        #expect(santiago.component(.day, from: today.0) == 6)
        #expect(santiago.component(.day, from: today.1) == 7)
        // The week holding it is still seven calendar days.
        let week = try #require(range(.thisWeek, day, santiago))
        #expect(santiago.dateComponents([.day], from: week.0, to: week.1).day == 7)
        #expect(santiago.component(.weekday, from: week.0) == 2)
        // The day before is 24 hours and ends at the 01:00 start.
        let before = try #require(range(.today, santiago.at(2026, 9, 5, 12), santiago))
        #expect(before.1 == today.0)
        // A task due that day is counted 1 day late the next day, and
        // tomorrow's preset from the day before lands on it.
        let due = santiago.startOfDay(for: day)
        #expect(DateRules.days(from: due, to: santiago.at(2026, 9, 7, 0), calendar: santiago) == 1)
        #expect(DateRules.presets(now: santiago.at(2026, 9, 5, 20), calendar: santiago)[1].date == due)
        let t = TaskInfo(id: UUID(), status: .todo, due: due, createdAt: day, completedAt: nil)
        #expect(ViewRules.sections(.today, tasks: [t], now: day, calendar: santiago).flatMap(\.ids) == [t.id])
    }

    @Test func dstInTheMiddleOfTheNight() throws {
        // New York falls back on Sun 1 Nov 2026 (25-hour day) and springs
        // forward on Sun 8 Mar 2026 (23-hour day).
        let ny = calendar("America/New_York")
        let back = try #require(range(.today, ny.at(2026, 11, 1, 12), ny))
        #expect(back.1.timeIntervalSince(back.0) == 25 * 3600)
        let fwd = try #require(range(.today, ny.at(2026, 3, 8, 12), ny))
        #expect(fwd.1.timeIntervalSince(fwd.0) == 23 * 3600)
        // Next week from the Saturday before the change starts on a midnight.
        let next = try #require(range(.nextWeek, ny.at(2026, 10, 31, 23), ny))
        #expect(ny.dateComponents([.hour, .minute], from: next.0) == DateComponents(hour: 0, minute: 0))
        #expect(next.0 == ny.at(2026, 11, 2))
        #expect(DateRules.days(from: ny.at(2026, 10, 31), to: ny.at(2026, 11, 2, 23), calendar: ny) == 2)
    }

    // MARK: Sections, from the canvas frames (PLAN 9.2)

    struct Canvas {
        let cal: Calendar
        let now: Date
        var tasks: [TaskInfo] = []
        var names: [UUID: String] = [:]

        init(cal: Calendar, now: Date) {
            (self.cal, self.now) = (cal, now)
            var t = 0
            func add(_ name: String, _ status: Status = .todo, due: (Int, Int)? = nil, done: (Int, Int)? = nil) {
                let id = UUID()
                t += 1
                tasks.append(TaskInfo(
                    id: id, status: status, due: due.map { cal.at(2026 + ($0.0 == 1 ? 1 : 0), $0.0, $0.1) },
                    createdAt: now.addingTimeInterval(Double(t - 100) * 60),
                    completedAt: done.map { cal.at(2026, $0.0, $0.1, 8) }))
                names[id] = name
            }
            add("Crash on launch"); add("Call the bank")
            add("ENG-482", .inProgress, due: (12, 10))
            add("Reply to landlord", due: (12, 8))
            add("Send invoice", due: (12, 10))
            add("Review checklist", due: (12, 10))
            add("Book dentist", .done, due: (12, 10), done: (12, 10))
            add("Draft Q1", due: (12, 11))
            add("Renew insurance", due: (12, 12))
            add("Follow up", due: (12, 14))
            add("Prepare demo", due: (12, 16))
            add("Expenses", due: (12, 18))
            add("Year-end", due: (12, 21))
            add("Back up", due: (12, 31))
            add("Domain", due: (1, 4))
            add("Taxes", due: (1, 15))
            add("Keyboard", .done, due: (12, 9), done: (12, 9))
            add("Résumé", .done, due: (12, 7), done: (12, 7))
        }

        func view(_ kind: ViewKind) -> [(ListSection.Kind, [String])] {
            ViewRules.sections(kind, tasks: tasks, now: now, calendar: cal).map { ($0.kind, $0.ids.map { names[$0]! }) }
        }
    }

    var canvas: Canvas { Canvas(cal: cal, now: now) }
    func day(_ d: Int, _ m: Int = 12) -> ListSection.Kind { .day(cal.at(m == 1 ? 2027 : 2026, m, d)) }

    @Test func todayHasInProgressOverdueAndToday() {
        let v = canvas.view(.today)
        #expect(v.map(\.0) == [.inProgress, .overdue, .today])
        #expect(v.map(\.1) == [["ENG-482"], ["Reply to landlord"], ["Send invoice", "Review checklist", "Book dentist"]])
    }

    @Test func weekAndMonthViewsAreByDayAndOverlap() {
        let week = canvas.view(.thisWeek)
        #expect(week.map(\.0) == [day(8), day(10), day(11), day(12)])
        #expect(week[1].1 == ["ENG-482", "Send invoice", "Review checklist", "Book dentist"])
        #expect(canvas.view(.nextWeek).map(\.1) == [["Follow up"], ["Prepare demo"], ["Expenses"]])
        #expect(canvas.view(.thisMonth).map(\.0) == [day(8), day(10), day(11), day(12), day(14), day(16), day(18), day(21), day(31)])
        #expect(canvas.view(.nextMonth).map(\.0) == [day(4, 1), day(15, 1)])
    }

    @Test func inboxAndDone() {
        #expect(canvas.view(.inbox).map(\.0) == [.plain])
        #expect(canvas.view(.inbox).map(\.1) == [["Crash on launch", "Call the bank"]])
        // Every completed task, newest first, by the day it was completed.
        #expect(canvas.view(.done).map(\.0) == [day(10), day(9), day(7)])
        #expect(canvas.view(.done).map(\.1) == [["Book dentist"], ["Keyboard"], ["Résumé"]])
    }

    @Test func sidebarCountsMatchTheCanvas() {
        let counts = ViewKind.allCases.map { ViewRules.count($0, tasks: canvas.tasks, now: now, calendar: cal) }
        #expect(counts == [2, 4, 6, 3, 11, 2, nil])
    }

    @Test func aTaskAppearsOnceInToday() {
        // In progress and overdue: only under In progress.
        var c = canvas
        c.tasks[3].status = .inProgress
        let v = c.view(.today)
        #expect(v.map(\.1) == [["Reply to landlord", "ENG-482"], ["Send invoice", "Review checklist", "Book dentist"]])
        let ids = ViewRules.sections(.today, tasks: c.tasks, now: now, calendar: cal).flatMap(\.ids)
        #expect(Set(ids).count == ids.count)
        // An undated or future In progress task is in Today too, and counted.
        c.tasks[0].status = .inProgress
        c.tasks[9].status = .inProgress
        #expect(c.view(.today)[0].1 == ["Reply to landlord", "ENG-482", "Follow up", "Crash on launch"])
        #expect(ViewRules.count(.today, tasks: c.tasks, now: now, calendar: cal) == 6)
    }

    @Test func doneStaysUntilTheEndOfTheDay() {
        // Overdue task marked Done today stays in Overdue, not counted.
        var c = canvas
        c.tasks[3].status = .done
        c.tasks[3].completedAt = now
        #expect(c.view(.today)[1] == (.overdue, ["Reply to landlord"]))
        #expect(ViewRules.count(.today, tasks: c.tasks, now: now, calendar: cal) == 3)
        // The next day, Done tasks have left every time view.
        let tomorrow = cal.at(2026, 12, 11, 0)
        let next = ViewRules.sections(.thisWeek, tasks: c.tasks, now: tomorrow, calendar: cal)
            .flatMap(\.ids).map { c.names[$0]! }
        #expect(!next.contains("Book dentist"))
        #expect(!next.contains("Reply to landlord"))
        #expect(next.contains("Send invoice"))
    }

    @Test func inProgressMarkedDoneStaysInTodayUntilTheDayEnds() {
        // Follow up (due Mon 14) is In progress, so it is in Today; marked
        // Done it stays there, struck through, and is not counted.
        var c = canvas
        let id = c.tasks[9].id
        c.tasks[9].status = .done
        c.tasks[9].completedAt = now
        let kept: Set<UUID> = [id]
        let v = ViewRules.sections(.today, tasks: c.tasks, markedDoneFromInProgress: kept, now: now, calendar: cal)
        #expect(v.map(\.kind) == [.inProgress, .overdue, .today])
        #expect(v[0].ids.map { c.names[$0]! } == ["ENG-482", "Follow up"])
        #expect(ViewRules.count(.today, tasks: c.tasks, now: now, calendar: cal) == 4)
        // Without the mark it would have left Today at once.
        #expect(!ViewRules.sections(.today, tasks: c.tasks, now: now, calendar: cal).flatMap(\.ids).contains(id))
        // Only marked tasks stay: another task Done today, due Wednesday,
        // does not join Today.
        c.tasks[10].status = .done
        c.tasks[10].completedAt = now
        #expect(!ViewRules.sections(.today, tasks: c.tasks, markedDoneFromInProgress: kept, now: now, calendar: cal)
            .flatMap(\.ids).contains(c.tasks[10].id))
        // The next day it is gone.
        let tomorrow = cal.at(2026, 12, 11, 9)
        #expect(!ViewRules.sections(.today, tasks: c.tasks, markedDoneFromInProgress: kept, now: tomorrow, calendar: cal)
            .flatMap(\.ids).contains(id))
    }

    @Test func viewShowingFindsWhereUndoGoes() {
        let c = canvas
        let ids = { (name: String) in Set(c.names.filter { $0.value == name }.keys) }
        let view = { (name: String) in ViewRules.view(showing: ids(name), tasks: c.tasks, now: now, calendar: cal) }
        #expect(view("Call the bank") == .inbox)
        #expect(view("Send invoice") == .today)
        #expect(view("Draft Q1") == .thisWeek)
        #expect(view("Follow up") == .nextWeek)
        #expect(view("Domain") == .nextMonth)
        #expect(view("Keyboard") == .done)
        let far = TaskInfo(id: UUID(), status: .todo, due: cal.at(2027, 6, 1), createdAt: now, completedAt: nil)
        #expect(ViewRules.view(showing: [far.id], tasks: [far], now: now, calendar: cal) == nil)
    }

    /// Review M2, should-fix 6: a range start that skipped `startOfDay`
    /// would carry Santiago's 01:00 day start into next week.
    @Test func nextWeekFromTheDayWithNoMidnightStartsAtMidnight() throws {
        let santiago = calendar("America/Santiago", firstWeekday: 1)
        let next = try #require(range(.nextWeek, santiago.at(2026, 9, 6, 12), santiago))
        #expect(next.0 == santiago.at(2026, 9, 13))
        #expect(santiago.dateComponents([.hour, .minute], from: next.0) == DateComponents(hour: 0, minute: 0))
    }

    /// Review M2, should-fix 6: Done groups by completion day, not due day.
    @Test func doneGroupsByCompletionDay() {
        let t = TaskInfo(id: UUID(), status: .done, due: cal.at(2026, 12, 3), createdAt: now, completedAt: cal.at(2026, 12, 9, 15))
        #expect(ViewRules.sections(.done, tasks: [t], now: now, calendar: cal).map(\.kind) == [day(9)])
    }

    @Test func overdueIsBeforeTodayAndNotDone() {
        let t = { (due: Date?, s: Status) in TaskInfo(id: UUID(), status: s, due: due, createdAt: now, completedAt: nil) }
        #expect(ViewRules.isOverdue(t(cal.at(2026, 12, 9), .todo), now: now, calendar: cal))
        #expect(ViewRules.isOverdue(t(cal.at(2026, 12, 9), .inProgress), now: now, calendar: cal))
        #expect(!ViewRules.isOverdue(t(cal.at(2026, 12, 9), .done), now: now, calendar: cal))
        #expect(!ViewRules.isOverdue(t(cal.at(2026, 12, 10), .todo), now: cal.at(2026, 12, 10, 23), calendar: cal))
        #expect(!ViewRules.isOverdue(t(nil, .todo), now: now, calendar: cal))
    }

    @Test func newTaskDateKeepsItInTheView() {
        let due = { ViewRules.newTaskDue($0, now: now, calendar: cal) }
        #expect(due(.inbox) == nil)
        #expect(due(.done) == nil)
        #expect(due(.today) == cal.at(2026, 12, 10))
        #expect(due(.thisWeek) == cal.at(2026, 12, 10))
        #expect(due(.thisMonth) == cal.at(2026, 12, 10))
        #expect(due(.nextWeek) == cal.at(2026, 12, 14))
        #expect(due(.nextMonth) == cal.at(2027, 1, 1))
        for kind in ViewKind.allCases where kind != .inbox && kind != .done {
            let t = TaskInfo(id: UUID(), status: .todo, due: due(kind), createdAt: now, completedAt: nil)
            #expect(ViewRules.sections(kind, tasks: [t], now: now, calendar: cal).flatMap(\.ids) == [t.id])
        }
    }

    @Test func subtitles() {
        let s = { ViewRules.subtitle($0, doneCount: 3, now: now, calendar: cal) }
        #expect(ViewKind.allCases.map(s) == [
            "No date yet", "Thu 10 Dec", "7 – 13 Dec", "14 – 20 Dec", "December 2026", "January 2027", "3 completed",
        ])
    }

    @Test func nextAndPreviousViewWrap() {
        #expect(ViewKind.inbox.next(by: 1) == .today)
        #expect(ViewKind.done.next(by: 1) == .inbox)
        #expect(ViewKind.inbox.next(by: -1) == .done)
        #expect(ViewKind.allCases.map(\.title) == ["Inbox", "Today", "This Week", "Next Week", "This Month", "Next Month", "Done"])
    }
}
