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

    func period(_ unit: Calendar.Component, _ offset: Int = 0, _ now: Date? = nil, _ c: Calendar? = nil) -> (Date, Date) {
        ViewRules.period(unit, offset: offset, now: now ?? self.now, calendar: c ?? cal)
    }

    @Test func periodsForTheCanvasWeek() {
        #expect(period(.day) == (cal.at(2026, 12, 10), cal.at(2026, 12, 11)))
        #expect(period(.weekOfYear) == (cal.at(2026, 12, 7), cal.at(2026, 12, 14)))
        #expect(period(.weekOfYear, 1) == (cal.at(2026, 12, 14), cal.at(2026, 12, 21)))
        #expect(period(.month) == (cal.at(2026, 12, 1), cal.at(2027, 1, 1)))
        #expect(period(.month, 1) == (cal.at(2027, 1, 1), cal.at(2027, 2, 1)))
        #expect(ViewRules.tomorrow(now: now, calendar: cal) == cal.at(2026, 12, 11))
    }

    @Test func weekStartFollowsFirstWeekday() {
        let sunday = calendar(firstWeekday: 1)
        #expect(period(.weekOfYear, 0, sunday.at(2026, 12, 10, 9), sunday) == (sunday.at(2026, 12, 6), sunday.at(2026, 12, 13)))
        // On the first weekday itself, the week starts that day.
        #expect(period(.weekOfYear, 0, cal.at(2026, 12, 7, 0)) == (cal.at(2026, 12, 7), cal.at(2026, 12, 14)))
        // Sunday night is still the Monday week.
        #expect(period(.weekOfYear, 0, cal.at(2026, 12, 13, 23)).0 == cal.at(2026, 12, 7))
    }

    @Test func yearRolloverAndMonthEdges() {
        let nye = cal.at(2026, 12, 31, 22)
        // The week of Thu 31 Dec 2026 runs Mon 28 Dec to Sun 3 Jan.
        #expect(period(.weekOfYear, 0, nye) == (cal.at(2026, 12, 28), cal.at(2027, 1, 4)))
        #expect(period(.month, 1, nye) == (cal.at(2027, 1, 1), cal.at(2027, 2, 1)))
        #expect(period(.day, 0, nye) == (cal.at(2026, 12, 31), cal.at(2027, 1, 1)))
        // 31 January: next month is February (28 days), not 3 March.
        #expect(period(.month, 1, cal.at(2027, 1, 31, 12)) == (cal.at(2027, 2, 1), cal.at(2027, 3, 1)))
        #expect(period(.month, 0, cal.at(2028, 2, 15)) == (cal.at(2028, 2, 1), cal.at(2028, 3, 1)))
    }

    @Test func dstAtMidnight() {
        // America/Santiago: clocks went from 00:00 to 01:00 on 6 Sep 2026,
        // so that day has no midnight and is 23 hours long.
        let santiago = calendar("America/Santiago")
        let day = santiago.at(2026, 9, 6, 12)
        let today = period(.day, 0, day, santiago)
        #expect(today.1.timeIntervalSince(today.0) == 23 * 3600)
        #expect(santiago.component(.day, from: today.0) == 6)
        #expect(santiago.component(.day, from: today.1) == 7)
        // The week holding it is still seven calendar days.
        let week = period(.weekOfYear, 0, day, santiago)
        #expect(santiago.dateComponents([.day], from: week.0, to: week.1).day == 7)
        #expect(santiago.component(.weekday, from: week.0) == 2)
        // The day before is 24 hours and ends at the 01:00 start.
        #expect(period(.day, 0, santiago.at(2026, 9, 5, 12), santiago).1 == today.0)
        // A task due that day is counted 1 day late the next day, and
        // tomorrow's preset from the day before lands on it.
        let due = santiago.startOfDay(for: day)
        #expect(DateRules.days(from: due, to: santiago.at(2026, 9, 7, 0), calendar: santiago) == 1)
        #expect(DateRules.presets(now: santiago.at(2026, 9, 5, 20), calendar: santiago)[1].date == due)
        let t = TaskInfo(id: UUID(), status: .todo, due: due, createdAt: day, completedAt: nil)
        #expect(ViewRules.sections(.today, tasks: [t], now: day, calendar: santiago).flatMap(\.ids) == [t.id])
        // From the day before, it is in Upcoming: tomorrow starts at 01:00.
        #expect(ViewRules.home(t, now: santiago.at(2026, 9, 5, 20), calendar: santiago) == .upcoming)
    }

    @Test func dstInTheMiddleOfTheNight() {
        // New York falls back on Sun 1 Nov 2026 (25-hour day) and springs
        // forward on Sun 8 Mar 2026 (23-hour day).
        let ny = calendar("America/New_York")
        let back = period(.day, 0, ny.at(2026, 11, 1, 12), ny)
        #expect(back.1.timeIntervalSince(back.0) == 25 * 3600)
        let fwd = period(.day, 0, ny.at(2026, 3, 8, 12), ny)
        #expect(fwd.1.timeIntervalSince(fwd.0) == 23 * 3600)
        // Next week from the Saturday before the change starts on a midnight.
        let next = period(.weekOfYear, 1, ny.at(2026, 10, 31, 23), ny)
        #expect(ny.dateComponents([.hour, .minute], from: next.0) == DateComponents(hour: 0, minute: 0))
        #expect(next.0 == ny.at(2026, 11, 2))
    }

    /// Review M2, should-fix 6: a range start that skipped `startOfDay`
    /// would carry Santiago's 01:00 day start into next week.
    @Test func nextWeekFromTheDayWithNoMidnightStartsAtMidnight() {
        let santiago = calendar("America/Santiago", firstWeekday: 1)
        let next = period(.weekOfYear, 1, santiago.at(2026, 9, 6, 12), santiago)
        #expect(next.0 == santiago.at(2026, 9, 13))
        #expect(santiago.dateComponents([.hour, .minute], from: next.0) == DateComponents(hour: 0, minute: 0))
    }

    // MARK: Upcoming's sections

    /// The ranges on the four days of RESEARCH Part 6, 3 (Monday weeks):
    /// each is `[start, end)`, and an empty one has start == end.
    @Test func upcomingRangesOnFourDays() {
        func ranges(_ y: Int, _ m: Int, _ d: Int, _ c: Calendar? = nil) -> [String] {
            let c = c ?? cal
            return UpcomingRange.allCases.map { r in
                let (s, e) = ViewRules.range(r, now: c.at(y, m, d, 9), calendar: c)
                let f = { DateRules.format($0, "d MMM", c) }
                guard let e else { return "\(f(s)) on" }
                return s == e ? "empty" : "\(f(s)) – \(f(c.date(byAdding: .day, value: -1, to: e)!))"
            }
        }
        #expect(ranges(2026, 12, 10) == ["11 Dec – 13 Dec", "14 Dec – 20 Dec", "21 Dec – 31 Dec", "1 Jan – 31 Jan", "1 Feb on"])
        #expect(ranges(2026, 12, 13) == ["empty", "14 Dec – 20 Dec", "21 Dec – 31 Dec", "1 Jan – 31 Jan", "1 Feb on"])
        #expect(ranges(2026, 12, 24) == ["25 Dec – 27 Dec", "28 Dec – 3 Jan", "empty", "4 Jan – 31 Jan", "1 Feb on"])
        #expect(ranges(2026, 12, 31) == ["1 Jan – 3 Jan", "4 Jan – 10 Jan", "empty", "11 Jan – 31 Jan", "1 Feb on"])
        // Sunday weeks: Saturday's This Week is empty, Sunday's runs a week.
        let sun = calendar(firstWeekday: 1)
        #expect(ranges(2026, 12, 12, sun) == ["empty", "13 Dec – 19 Dec", "20 Dec – 31 Dec", "1 Jan – 31 Jan", "1 Feb on"])
        #expect(ranges(2026, 12, 13, sun) == ["14 Dec – 19 Dec", "20 Dec – 26 Dec", "27 Dec – 31 Dec", "1 Jan – 31 Jan", "1 Feb on"])
        // Next week running past the end of next month: Next Month is empty
        // and Later starts where next week ends (Sat 30 Jan, Monday weeks).
        #expect(ranges(2027, 1, 30) == ["31 Jan – 31 Jan", "1 Feb – 7 Feb", "empty", "8 Feb – 28 Feb", "1 Mar on"])
    }

    @Test func rangeLabels() {
        let label = { (r: UpcomingRange, at: Date) in ViewRules.rangeLabel(r, now: at, calendar: cal) }
        #expect(UpcomingRange.allCases.map { label($0, now) } == ["11 – 13 Dec", "14 – 20 Dec", "21 – 31 Dec", "January", nil])
        // Across a month, one day, empty, and a month that is not whole.
        let dec24 = cal.at(2026, 12, 24, 9)
        #expect(label(.nextWeek, dec24) == "28 Dec – 3 Jan")
        #expect(label(.thisMonth, dec24) == nil)
        #expect(label(.nextMonth, dec24) == "4 – 31 Jan")
        #expect(label(.thisWeek, cal.at(2026, 12, 12, 9)) == "Sun 13 Dec")
        #expect(UpcomingRange.allCases.map(\.title) == ["This Week", "Next Week", "This Month", "Next Month", "Later"])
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
                    id: id, status: status, due: due.map { cal.at($0.0 < 6 ? 2027 : 2026, $0.0, $0.1) },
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
            add("Passport", due: (3, 2))
            add("Keyboard", .done, due: (12, 9), done: (12, 9))
            add("Résumé", .done, due: (12, 7), done: (12, 7))
        }

        func id(_ name: String) -> UUID { names.first { $0.value == name }!.key }
        func index(_ name: String) -> Int { tasks.firstIndex { $0.id == id(name) }! }

        func view(_ kind: ViewKind, kept: Set<UUID> = [], at: Date? = nil) -> [(ListSection.Kind, [String])] {
            ViewRules.sections(kind, tasks: tasks, markedDoneFromInProgress: kept, now: at ?? now, calendar: cal)
                .map { ($0.kind, $0.ids.map { names[$0]! }) }
        }

        func counts(at: Date? = nil) -> [Int?] {
            ViewKind.allCases.map { ViewRules.count($0, tasks: tasks, now: at ?? now, calendar: cal) }
        }
    }

    var canvas: Canvas { Canvas(cal: cal, now: now) }
    func day(_ d: Int, _ m: Int = 12) -> ListSection.Kind { .day(cal.at(m == 1 ? 2027 : 2026, m, d)) }

    @Test func todayHasInProgressOverdueAndToday() {
        let v = canvas.view(.today)
        #expect(v.map(\.0) == [.inProgress, .overdue, .today])
        #expect(v.map(\.1) == [["ENG-482"], ["Reply to landlord"], ["Send invoice", "Review checklist", "Book dentist"]])
    }

    /// Canvas frame "Proposal (Q19): Upcoming, one list".
    @Test func upcomingIsOneListInFiveSections() {
        let v = canvas.view(.upcoming)
        #expect(v.map(\.0) == UpcomingRange.allCases.map(ListSection.Kind.upcoming))
        #expect(v.map(\.1) == [
            ["Draft Q1", "Renew insurance"], ["Follow up", "Prepare demo", "Expenses"], ["Year-end", "Back up"],
            ["Domain", "Taxes"], ["Passport"],
        ])
        // A range with no tasks is not drawn.
        var c = canvas
        c.tasks.removeAll { ["Year-end", "Back up"].contains(c.names[$0.id]) }
        #expect(c.view(.upcoming).map(\.0) == [.upcoming(.thisWeek), .upcoming(.nextWeek), .upcoming(.nextMonth), .upcoming(.later)])
        // On Sunday the 13th, This Week is empty and Draft Q1 is overdue in Today.
        let sunday = cal.at(2026, 12, 13, 9)
        #expect(canvas.view(.upcoming, at: sunday).first?.0 == .upcoming(.nextWeek))
        #expect(canvas.view(.today, at: sunday).first { $0.0 == .overdue }?.1 == ["Reply to landlord", "Send invoice", "Review checklist", "Draft Q1", "Renew insurance"])
    }

    @Test func inboxAndDone() {
        #expect(canvas.view(.inbox).map(\.0) == [.plain])
        #expect(canvas.view(.inbox).map(\.1) == [["Crash on launch", "Call the bank"]])
        // Every completed task, newest first, by the day it was completed.
        #expect(canvas.view(.done).map(\.0) == [day(10), day(9), day(7)])
        #expect(canvas.view(.done).map(\.1) == [["Book dentist"], ["Keyboard"], ["Résumé"]])
    }

    /// Canvas frames "Proposal (Q19)": 2 + 6 + 9 = 17, with Prepare demo and
    /// Call the bank started.
    @Test func sidebarCountsAddUpToTheOpenTasks() {
        #expect(canvas.counts() == [2, 4, 10, 0, nil, 16, 0])
        var c = canvas
        c.tasks[c.index("Prepare demo")].status = .inProgress
        c.tasks[c.index("Call the bank")].status = .inProgress
        #expect(c.counts() == [1, 6, 9, 0, nil, 16, 0])
        #expect(c.tasks.filter { $0.status != .done }.count == 16)
    }

    /// Canvas frame "Proposal (Q19): Today, one home per task": In progress
    /// is in Today only, whatever its date, and nowhere else.
    @Test func inProgressLivesInTodayOnly() {
        var c = canvas
        c.tasks[c.index("Prepare demo")].status = .inProgress
        c.tasks[c.index("Call the bank")].status = .inProgress
        c.tasks[c.index("Reply to landlord")].status = .inProgress
        #expect(c.view(.today).map(\.1) == [
            ["Reply to landlord", "ENG-482", "Prepare demo", "Call the bank"], ["Send invoice", "Review checklist", "Book dentist"],
        ])
        #expect(!c.view(.upcoming).flatMap(\.1).contains("Prepare demo"))
        #expect(!c.view(.inbox).flatMap(\.1).contains("Call the bank"))
    }

    @Test func doneStaysInItsOneHomeUntilTheDayEnds() {
        var c = canvas
        for name in ["Reply to landlord", "Call the bank", "Follow up"] {
            c.tasks[c.index(name)].status = .done
            c.tasks[c.index(name)].completedAt = now
        }
        // Dimmed in place, once, and not counted.
        #expect(c.view(.today)[1] == (.overdue, ["Reply to landlord"]))
        #expect(c.view(.inbox).flatMap(\.1) == ["Crash on launch", "Call the bank"])
        #expect(c.view(.upcoming)[1].1 == ["Follow up", "Prepare demo", "Expenses"])
        #expect(c.counts() == [1, 3, 9, 0, nil, 13, 0])
        // The next day they are only in Done.
        let tomorrow = cal.at(2026, 12, 11, 0)
        let shown = [ViewKind.inbox, .today, .upcoming].flatMap { c.view($0, at: tomorrow).flatMap(\.1) }
        for name in ["Reply to landlord", "Call the bank", "Follow up", "Book dentist"] { #expect(!shown.contains(name)) }
        #expect(c.view(.done, at: tomorrow).first?.1.contains("Follow up") == true)
    }

    @Test func inProgressMarkedDoneStaysInTodayUntilTheDayEnds() {
        // Follow up (due Mon 14) and Call the bank (no date) are In progress,
        // so in Today; marked Done they stay there, struck through, and are
        // not counted, nor shown in Upcoming or the Inbox.
        var c = canvas
        let ids: Set<UUID> = [c.id("Follow up"), c.id("Call the bank")]
        for i in c.tasks.indices where ids.contains(c.tasks[i].id) {
            c.tasks[i].status = .done
            c.tasks[i].completedAt = now
        }
        let v = c.view(.today, kept: ids)
        #expect(v.map(\.0) == [.inProgress, .overdue, .today])
        #expect(v[0].1 == ["ENG-482", "Follow up", "Call the bank"])
        #expect(!c.view(.upcoming, kept: ids).flatMap(\.1).contains("Follow up"))
        #expect(!c.view(.inbox, kept: ids).flatMap(\.1).contains("Call the bank"))
        #expect(c.counts() == [1, 4, 9, 0, nil, 14, 0])
        // Without the mark they would be in their dated or undated home.
        #expect(c.view(.upcoming).flatMap(\.1).contains("Follow up"))
        // The next day they are gone.
        #expect(!c.view(.today, kept: ids, at: cal.at(2026, 12, 11, 9)).flatMap(\.1).contains("Follow up"))
    }

    @Test func viewShowingFindsWhereUndoGoes() {
        let c = canvas
        let view = { (name: String) in ViewRules.view(showing: [c.id(name)], tasks: c.tasks, now: now, calendar: cal) }
        #expect(view("Call the bank") == .inbox)
        #expect(view("Send invoice") == .today)
        #expect(view("Draft Q1") == .upcoming)
        #expect(view("Passport") == .upcoming)
        #expect(view("Book dentist") == .today)
        #expect(view("Keyboard") == .done)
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
        #expect(ViewKind.allCases.map(due) == [nil, cal.at(2026, 12, 10), cal.at(2026, 12, 11), nil, nil, nil, nil])
    }

    @Test func subtitles() {
        let s = { ViewRules.subtitle($0, doneCount: 3, now: now, calendar: cal) }
        #expect(ViewKind.allCases.map(s) == ["Not sorted yet", "Thu 10 Dec", "From tomorrow", "No date", "3 completed", "Every open task",
                                         "Deleted after 30 days"])
    }

    @Test func nextAndPreviousViewWrap() {
        #expect(ViewKind.inbox.next(by: 1) == .today)
        #expect(ViewKind.upcoming.next(by: 1) == .anytime)
        #expect(ViewKind.done.next(by: 1) == .all)
        #expect(ViewKind.all.next(by: 1) == .deleted)
        #expect(ViewKind.deleted.next(by: 1) == .inbox)
        #expect(ViewKind.inbox.next(by: -1) == .deleted)
        #expect(ViewKind.allCases.map(\.title) == ["Inbox", "Today", "Upcoming", "Anytime", "Done", "All",
                                                       "Recently Deleted"])
    }

    // MARK: One home per task, over many generated tasks and days

    /// SplitMix64, so a failure reproduces from its seed.
    struct RNG: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    /// The rules restated plainly, not through `ViewRules.home`: for every
    /// generated day and task list, each open task is in exactly one of
    /// Inbox, Today, Upcoming and Anytime, once, and in the one the rules
    /// name, and in All once;
    /// a Done task completed today is in at most one; counts add up to the
    /// open tasks; undo always finds a view; Upcoming's sections are in
    /// order, hold dates inside their ranges, and none is empty; and a task
    /// added in a view stays in it.
    @Test(arguments: 0..<40) func oneHomePerTask(seed: UInt64) {
        var rng = RNG(state: seed)
        let zones = ["Asia/Kuala_Lumpur", "America/Santiago", "America/New_York", "Europe/London", "Pacific/Kiritimati", "Pacific/Pago_Pago"]
        let c = calendar(zones.randomElement(using: &rng)!, firstWeekday: Int.random(in: 1...7, using: &rng))
        // A day in 2026–2028, often a week, month or year end.
        let base = c.at(2026, 1, 1, 0)
        var now = c.date(byAdding: .day, value: Int.random(in: 0..<1095, using: &rng), to: base)!
        if Bool.random(using: &rng) {
            now = [c.at(2026, 12, 31), c.at(2027, 1, 31), c.at(2028, 2, 29), c.at(2026, 9, 6, 12), c.at(2026, 11, 1),
                   c.at(2027, 6, 30)].randomElement(using: &rng)!
        }
        now = now.addingTimeInterval(Double(Int.random(in: 0..<86_000, using: &rng)))
        let today = c.startOfDay(for: now)
        let tomorrow = c.startOfDay(for: c.date(byAdding: .day, value: 1, to: today)!)
        let dayAt = { (offset: Int) in c.startOfDay(for: c.date(byAdding: .day, value: offset, to: today)!) }

        var tasks: [TaskInfo] = []
        var kept: Set<UUID> = []
        for i in 0..<Int.random(in: 0...60, using: &rng) {
            let status = Status.allCases.randomElement(using: &rng)!
            let due: Date? = Int.random(in: 0..<5, using: &rng) == 0 ? nil
                : dayAt([Int.random(in: -400...(-1), using: &rng), 0, 1, Int.random(in: 1...70, using: &rng),
                         Int.random(in: 60...900, using: &rng)].randomElement(using: &rng)!)
            let completed: Date? = status != .done ? nil
                : Bool.random(using: &rng) ? today.addingTimeInterval(Double(Int.random(in: 0..<80_000, using: &rng)))
                : dayAt(-Int.random(in: 1...30, using: &rng))
            let t = TaskInfo(id: UUID(), status: status, due: due, createdAt: now.addingTimeInterval(Double(i)), completedAt: completed,
                             leftInbox: Bool.random(using: &rng))
            if status == .done, completed.map({ $0 >= today }) ?? false, Int.random(in: 0..<4, using: &rng) == 0 { kept.insert(t.id) }
            tasks.append(t)
        }

        func expected(_ t: TaskInfo) -> ViewKind {
            if t.status == .inProgress || kept.contains(t.id) { return .today }
            guard let due = t.due else { return t.leftInbox ? .anytime : .inbox }
            return due < tomorrow ? .today : .upcoming
        }
        let views: [ViewKind] = [.inbox, .today, .upcoming, .anytime]
        let all = ViewRules.sections(.all, tasks: tasks, markedDoneFromInProgress: kept, now: now, calendar: c).flatMap(\.ids)
        let shown = Dictionary(uniqueKeysWithValues: views.map { kind in
            (kind, ViewRules.sections(kind, tasks: tasks, markedDoneFromInProgress: kept, now: now, calendar: c).flatMap(\.ids))
        })
        for t in tasks {
            let homes = views.flatMap { kind in shown[kind]!.filter { $0 == t.id }.map { _ in kind } }
            let doneToday = t.status == .done && (t.completedAt.map { $0 >= today } ?? false)
            if t.status != .done || doneToday {
                #expect(homes == [expected(t)], "seed \(seed): \(t)")
                #expect(all.count { $0 == t.id } == 1, "seed \(seed): \(t)")
            } else {
                #expect(homes.isEmpty, "seed \(seed): \(t)")
                #expect(!all.contains(t.id), "seed \(seed): \(t)")
            }
            #expect(ViewRules.view(showing: [t.id], tasks: tasks, markedDoneFromInProgress: kept, now: now, calendar: c) != nil)
        }
        let counts = views.map { ViewRules.count($0, tasks: tasks, now: now, calendar: c)! }
        #expect(counts.reduce(0, +) == tasks.filter { $0.status != .done }.count, "seed \(seed)")
        #expect(ViewRules.count(.all, tasks: tasks, now: now, calendar: c) == counts.reduce(0, +), "seed \(seed)")

        // Upcoming: ranges cover tomorrow on with no gap; sections are in
        // order, non-empty, and every date is inside its range.
        var start = tomorrow
        for r in UpcomingRange.allCases {
            let range = ViewRules.range(r, now: now, calendar: c)
            #expect(range.start == start, "seed \(seed): \(r)")
            start = range.end ?? start
        }
        // The section a date belongs in, worked out without ViewRules.range
        // (review M4.5 should-fix 3): whole days from today counted on a
        // UTC calendar from the year, month and day; the days into the week
        // from the first weekday; then the year and month as numbers.
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let ymd = { (d: Date) in c.dateComponents([.year, .month, .day], from: d) }
        let dayNumber = { (d: Date) in utc.date(from: ymd(d))!.timeIntervalSince1970 / 86_400 }
        let intoWeek = (c.component(.weekday, from: today) - c.firstWeekday + 7) % 7
        let (ty, tm) = (ymd(today).year!, ymd(today).month!)
        func expectedRange(_ due: Date) -> UpcomingRange {
            let days = Int((dayNumber(due) - dayNumber(today)).rounded())
            if days <= 6 - intoWeek { return .thisWeek }
            if days <= 13 - intoWeek { return .nextWeek }
            let (y, m) = (ymd(due).year!, ymd(due).month!)
            if y == ty, m == tm { return .thisMonth }
            if y * 12 + m == ty * 12 + tm + 1 { return .nextMonth }
            return .later
        }
        let byID = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0) })
        var last = tomorrow
        var order = -1
        for s in ViewRules.sections(.upcoming, tasks: tasks, markedDoneFromInProgress: kept, now: now, calendar: c) {
            guard case .upcoming(let r) = s.kind else { Issue.record("seed \(seed): \(s.kind)"); continue }
            let i = UpcomingRange.allCases.firstIndex(of: r)!
            #expect(i > order && !s.ids.isEmpty)
            order = i
            for id in s.ids {
                let due = byID[id]!.due!
                #expect(expectedRange(due) == r && due >= last, "seed \(seed): \(due)")
                last = due
            }
        }

        // ⌘N in a view gives a date that keeps the task there.
        for kind in views {
            let t = TaskInfo(id: UUID(), status: .todo, due: ViewRules.newTaskDue(kind, now: now, calendar: c), createdAt: now,
                             completedAt: nil, leftInbox: kind == .anytime)
            #expect(ViewRules.home(t, now: now, calendar: c) == kind, "seed \(seed): \(kind)")
        }
    }
}
