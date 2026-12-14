import Foundation
import Testing
@testable import DootCore

// The planned day, Things' "When" (user decision 2026-12-15): one deadline, one plan.

@Suite struct PlannedViewRulesTests {
    let cal = calendar()
    var now: Date { cal.at(2026, 12, 10, 9) }

    func task(due: Date? = nil, planned: Date? = nil, status: Status = .todo, leftInbox: Bool = false) -> TaskInfo {
        TaskInfo(id: UUID(), status: status, due: due, createdAt: now, completedAt: nil, leftInbox: leftInbox, planned: planned)
    }

    @Test func plannedForTodayOrEarlierIsToday() {
        let home = { (t: TaskInfo) in ViewRules.home(t, now: now, calendar: cal) }
        #expect(home(task(planned: cal.at(2026, 12, 10))) == .today)
        // Rolls over: planned yesterday, still Today, not overdue for it.
        let yesterday = task(planned: cal.at(2026, 12, 9))
        #expect(home(yesterday) == .today)
        #expect(!ViewRules.isOverdue(yesterday, now: now, calendar: cal))
        // Planned for later (not offered in 1.1): by its due date as before.
        #expect(home(task(planned: cal.at(2026, 12, 14))) == .inbox)
        // Planned with a due date next week: Today (one home).
        #expect(home(task(due: cal.at(2026, 12, 18), planned: cal.at(2026, 12, 10))) == .today)
        // In progress still first.
        #expect(home(task(planned: cal.at(2026, 12, 9), status: .inProgress)) == .today)
    }

    @Test func aPlannedTaskPastItsDueDateIsOverdue() {
        let t = task(due: cal.at(2026, 12, 8), planned: cal.at(2026, 12, 10))
        #expect(ViewRules.isOverdue(t, now: now, calendar: cal))
        #expect(ViewRules.sections(.today, tasks: [t], now: now, calendar: cal).map(\.kind) == [.overdue])
    }

    @Test func rowAndSearchTexts() {
        let fri = cal.at(2026, 12, 18)
        #expect(DateRules.rowDueText(nil, status: .todo, section: .today, view: .today, now: now, calendar: cal, planned: true)?.text
            == "Planned")
        // A due date wins, even under the Today header.
        #expect(DateRules.rowDueText(fri, status: .todo, section: .today, view: .today, now: now, calendar: cal, planned: true)?.text
            == "Fri 18")
        #expect(DateRules.rowDueText(cal.at(2026, 12, 10), status: .todo, section: .today, view: .today, now: now, calendar: cal,
                                     planned: true) == nil)
        #expect(DateRules.searchRowText(nil, status: .todo, completedAt: nil, section: .plain, planned: true, now: now, calendar: cal)?.text
            == "Planned")
        #expect(RowLabel.text(title: "Read", status: .todo, due: "Planned", hasLink: false) == "Read, to do, planned for today")
    }
}

@MainActor @Suite struct PlannedListStateTests {
    @Test func planForTodayTogglesAndSortsOutOfTheInbox() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        #expect(h.state.menuState(h.tasks).planTitle == "Plan for Today")
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.record("Call the bank")?.plannedDay == h.day(2026, 12, 10))
        #expect(h.record("Call the bank")?.leftInbox == true)
        #expect(!h.rows.contains("Call the bank"))
        #expect(h.rows(.today).contains("Call the bank"))
        #expect(h.undoName == "Undo Plan for Today")
        #expect(h.allCounts[1] == 5)
        // Off Today again: an undated task goes to Anytime.
        h.show(.today)
        h.select("Call the bank")
        #expect(h.state.menuState(h.tasks).planTitle == "Remove from Today")
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.record("Call the bank")?.plannedDay == nil)
        #expect(h.rows(.anytime) == ["Call the bank"])
        h.undo()
        #expect(h.rows(.today).contains("Call the bank"))
        h.undo()
        #expect(h.rows(.inbox).contains("Call the bank"))
        #expect(h.record("Call the bank")?.leftInbox == false)
    }

    @Test func aDatedTaskPlannedLeavesUpcoming() {
        var h = Harness()
        h.show(.upcoming)
        h.select("Draft Q1 plan")
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(!h.rows.contains("Draft Q1 plan"))
        #expect(h.section(of: "Draft Q1 plan") == nil)
        h.show(.today)
        #expect(h.section(of: "Draft Q1 plan") == .today)
        // A mixed selection plans the rest.
        h.select("Draft Q1 plan", "Send November invoice")
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.record("Send November invoice")?.plannedDay == h.day(2026, 12, 10))
    }

    @Test func rollsOverAtTheDayChange() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { $0.togglePlanToday(nil, $1) }
        h.dayChanged(2026, 12, 11)
        #expect(h.rows(.today).contains("Call the bank"))
        #expect(!h.state.hasOverdue(h.tasks.filter { $0.title == "Call the bank" }))
    }

    @Test func doneClearsThePlanOnlyAfterItsDay() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { $0.togglePlanToday(nil, $1) }
        h.show(.today)
        h.select("Call the bank")
        h.space()
        h.space()
        // Space twice the same day: still planned, still in Today.
        #expect(h.record("Call the bank")?.plannedDay != nil)
        h.space()
        h.dayChanged(2026, 12, 11)
        h.show(.done)
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.setStatus(.todo, nil, now: clock, $1) }
        #expect(h.record("Call the bank")?.plannedDay == nil)
        #expect(!h.rows(.today).contains("Call the bank"))
    }

    @Test func recoverKeepsThePlan() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { $0.togglePlanToday(nil, $1) }
        h.show(.today)
        h.select("Call the bank")
        h.delete()
        h.show(.deleted)
        h.select("Call the bank")
        h.recover()
        #expect(h.record("Call the bank")?.plannedDay != nil)
        #expect(h.rows(.today).contains("Call the bank"))
    }

    @Test func startingDoesNotPlan() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        #expect(h.record("Call the bank")?.plannedDay == nil)
    }

    @Test func typedTodayInCaptureStaysADueDate() {
        guard case .insert(let r) = ListState.capture("Pay", due: CalendarDay(year: 2026, month: 12, day: 10), now: .now)
        else { Issue.record(); return }
        #expect(r.plannedDay == nil)
    }

    @Test func allShowsPlannedTasksInItsToday() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { $0.togglePlanToday(nil, $1) }
        h.show(.all)
        #expect(h.section(of: "Call the bank") == .today)
    }
}
