import Foundation
import Testing
@testable import DootCore

// The Fable review of the planned day and Today's counts (2026-12-15).

@MainActor @Suite struct PlannedFixesTests {
    /// Must-fix 1: ⌘T on a ⌘N card is the draft's plan; the card stays open.
    @Test func commandTOnANewCardPlansTheDraft() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Water plants")
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.state.editor?.isNew == true)
        #expect(h.state.editor?.draft?.plannedDay == h.day(2026, 12, 10))
        #expect(h.state.editor?.draft?.pillDateText == "Planned")
        #expect(h.undoName == "Undo Plan for Today")
        h.undo()
        #expect(h.state.editor?.draft?.plannedDay == nil)
        h.redo()
        h.returnKey()
        #expect(h.record("Water plants")?.plannedDay == h.day(2026, 12, 10))
        #expect(h.record("Water plants")?.leftInbox == true)
        // Kept in the Inbox until the view changes, then in Today.
        h.show(.today)
        #expect(h.rows.contains("Water plants"))
    }

    @Test func anEmptyCardLeavesNoDeadStep() {
        var h = Harness()
        h.newTask()
        h.run { $0.togglePlanToday(nil, $1) }
        h.esc()
        #expect(h.tasks.count == 20)
    }

    /// Must-fix 2 and should-fix 3: Move and a drop take the plan away.
    @Test func moveClearsThePlan() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { $0.togglePlanToday(nil, $1) }
        let bank = h.id("Call the bank")
        h.run { $0.move([bank], to: .anytime, $1) }
        #expect(h.record("Call the bank")?.plannedDay == nil)
        #expect(h.rows(.anytime) == ["Call the bank"])
        h.undo()
        #expect(h.record("Call the bank")?.plannedDay != nil)
        // ⇧⌘M in All.
        h.show(.all)
        h.select("Call the bank")
        h.move()
        #expect(h.record("Call the bank")?.plannedDay == nil)
    }

    /// Should-fix 4: a date after today takes the plan away; today or earlier keeps it.
    @Test func aLaterDueDateUnplans() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { $0.togglePlanToday(nil, $1) }
        h.show(.today)
        h.select("Call the bank")
        h.dueTomorrow()
        #expect(h.record("Call the bank")?.plannedDay == nil)
        #expect(h.rows(.upcoming).contains("Call the bank"))
        h.undo()
        #expect(h.record("Call the bank")?.plannedDay != nil)
        h.select("Call the bank")
        h.dueToday()
        #expect(h.record("Call the bank")?.plannedDay != nil)
    }

    /// Should-fix 5: planning leaves a task planned yesterday as it was.
    @Test func aPlanFromYesterdayIsNotRestamped() {
        var h = Harness(seed: false)
        let t = h.clock
        h.tasks = [TaskRecord(title: "Old plan", createdAt: t, plannedDay: h.day(2026, 12, 9)),
                   TaskRecord(title: "New", createdAt: t + 1)]
        h.show(.all)
        h.select("Old plan", "New")
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.record("Old plan")?.plannedDay == h.day(2026, 12, 9))
        #expect(h.record("New")?.plannedDay == h.day(2026, 12, 10))
    }

    @Test func planningInTheSameSectionKeepsThePlace() {
        var h = Harness()
        h.run { $0.reorder(.today, from: [1], to: 0, $1) }       // Review checklist to the top
        let key = h.record("Review launch checklist")?.sortIndex
        h.select("Review launch checklist")
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.record("Review launch checklist")?.sortIndex == key)
    }

    /// Should-fix 6: Today's own section is one manual-order group.
    @Test func todaysSectionIsOneGroup() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { $0.togglePlanToday(nil, $1) }
        h.show(.today)
        let section = { h.state.sections(h.tasks).first { $0.kind == .today }!.ids.map(h.title) }
        #expect(section().last == "Call the bank")
        // Drag the planned (undated) row above the due-today ones.
        let last = section().count - 1
        h.run { $0.reorder(.today, from: [last], to: 0, $1) }
        #expect(section().first == "Call the bank")
        h.select("Call the bank")
        h.run { $0.shift(by: 1, $1) }
        #expect(section()[1] == "Call the bank")
    }

    /// Should-fix 8: no plan on Done rows.
    @Test func doneRowsCannotBePlanned() {
        var h = Harness()
        h.select("Book dentist")
        #expect(!h.state.menuState(h.tasks).planEnabled)
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.undos.isEmpty)
        #expect(!h.state.isPlanned(TaskRecord(title: "x", status: .done, createdAt: h.clock, plannedDay: h.day(2026, 12, 10))))
    }

    @Test func reopenOnALaterDayAndItsUndo() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { $0.togglePlanToday(nil, $1) }
        h.show(.today)
        h.select("Call the bank")
        h.space()
        h.dayChanged(2026, 12, 11)
        h.show(.done)
        h.select("Call the bank")
        h.space()                                  // reopened a day later
        #expect(h.record("Call the bank")?.plannedDay == nil)
        h.undo()
        #expect(h.record("Call the bank")?.plannedDay != nil)
        #expect(h.statusOf("Call the bank") == .done)
        h.redo()
        #expect(h.record("Call the bank")?.plannedDay == nil)
    }

    @Test func reopenedTheSameDayKeepsThePlan() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.run { $0.togglePlanToday(nil, $1) }
        h.show(.today)
        h.select("Call the bank")
        h.space()
        h.run { [clock = h.clock] in $0.setStatus(.inProgress, nil, now: clock, $1) }
        #expect(h.record("Call the bank")?.plannedDay != nil)
    }

    /// Should-fix 9: the mutants.
    @Test func plannedAtTheTomorrowBoundary() {
        let cal = calendar()
        let now = cal.at(2026, 12, 10, 23)
        #expect(ViewRules.isPlanned(cal.at(2026, 12, 10), status: .todo, now: now, calendar: cal))
        #expect(!ViewRules.isPlanned(cal.at(2026, 12, 11), status: .todo, now: now, calendar: cal))
        #expect(!ViewRules.isPlanned(nil, status: .todo, now: now, calendar: cal))
        let t = TaskInfo(id: UUID(), status: .todo, due: nil, createdAt: now, completedAt: nil, planned: cal.at(2026, 12, 11))
        #expect(ViewRules.home(t, now: now, calendar: cal) == .inbox)
    }

    @Test func titlesAndUndoNamesToggle() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        #expect(h.state.planTitle(nil, h.tasks) == "Plan for Today")
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.undoName == "Undo Plan for Today")
        h.show(.today)
        h.select("Call the bank")
        #expect(h.state.planTitle(nil, h.tasks) == "Remove from Today")
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.undoName == "Undo Remove from Today")
        // An In progress planned task would stay in Today: "Unplan".
        h.undo()
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.select("Call the bank")
        #expect(h.state.planTitle(nil, h.tasks) == "Unplan")
        // Nothing selected: not "planned".
        h.state.selection = []
        #expect(!h.state.targetsPlanned(nil, h.tasks))
    }

    @Test func planClosesTheDatePopover() {
        var h = Harness()
        h.select("Send November invoice")
        h.popover()
        h.run { $0.togglePlanToday(nil, $1) }
        #expect(h.state.datePopoverID == nil)
    }

    @Test func searchSaysPlannedForAPlannedTaskOutOfTheInbox() {
        let cal = calendar()
        let now = cal.at(2026, 12, 10, 9)
        #expect(DateRules.searchRowText(nil, status: .todo, completedAt: nil, section: .plain, leftInbox: true, planned: true,
                                        now: now, calendar: cal)?.text == "Planned")
        #expect(DateRules.searchRowText(nil, status: .todo, completedAt: nil, section: .plain, leftInbox: true, planned: false,
                                        now: now, calendar: cal)?.text == "Anytime")
    }
}
