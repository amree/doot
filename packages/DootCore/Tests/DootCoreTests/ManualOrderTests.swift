import Foundation
import Testing
@testable import DootCore

// Manual order (user decision 2026-12-14): drag within a section, ⌥⌘↑ ⌥⌘↓.

@Suite struct ManualOrderKeyTests {
    @Test func keysBetweenAndAtTheEnds() {
        #expect(ManualOrder.keys(count: 1, after: 10, before: 20) == [15])
        #expect(ManualOrder.keys(count: 3, after: 0, before: 4) == [1, 2, 3])
        // At an end: `endStep` apart, so a task created a moment later still lands last.
        let e = ManualOrder.endStep
        #expect(ManualOrder.keys(count: 2, after: 10, before: nil) == [10 + e, 10 + 2 * e])
        #expect(ManualOrder.keys(count: 2, after: nil, before: 10) == [10 - 2 * e, 10 - e])
        // Unreachable from a move (a move always has a neighbour in its group); pinned.
        #expect(ManualOrder.keys(count: 2, after: nil, before: nil) == [0, e])
        #expect(ManualOrder.keys(count: 0, after: 1, before: 2) == [])
    }

    @Test func tooSmallAGapAsksForRenumbering() {
        #expect(ManualOrder.keys(count: 1, after: 10, before: 10.00001) == nil)
        #expect(ManualOrder.keys(count: 1, after: 10, before: 10.004).map { abs($0[0] - 10.002) < 1e-9 } == true)
        #expect(ManualOrder.renumbered(3, from: 5) == [5, 5 + ManualOrder.endStep, 5 + 2 * ManualOrder.endStep])
    }

    @Test func orderKeyFallsBackToCreationTime() {
        let t = Date(timeIntervalSinceReferenceDate: 1_000)
        #expect(ListRules.orderKey(sortIndex: nil, createdAt: t) == 1_000)
        #expect(ListRules.orderKey(sortIndex: 5, createdAt: t) == 5)
        // Same day: the key decides; equal keys: the older first.
        // 2,000 (moved) comes after a task never moved, created at 1,010.
        #expect(!ListRules.precedes(due: nil, createdAt: t, sortIndex: 2_000, due: nil, createdAt: t + 10, sortIndex: nil))
        #expect(ListRules.precedes(due: nil, createdAt: t + 10, sortIndex: 1_500, due: nil, createdAt: t, sortIndex: 2_000))
        #expect(ListRules.precedes(due: nil, createdAt: t, sortIndex: 7, due: nil, createdAt: t + 1, sortIndex: 7))
    }
}

@MainActor @Suite struct ManualOrderListStateTests {
    /// The seed keeps its order with no index set (a store from before).
    @Test func anOldStoreKeepsItsOrder() {
        let h = Harness()
        #expect(h.tasks.allSatisfy { $0.sortIndex == nil })
        #expect(h.rows(.inbox) == ["acme/api#42 Crash on launch", "Slack message (acme)", "Call the bank"])
    }

    @Test func dragWithinTheInbox() {
        var h = Harness()
        h.show(.inbox)
        // Call the bank (2) to the top (0).
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }
        #expect(h.rows == ["Call the bank", "acme/api#42 Crash on launch", "Slack message (acme)"])
        #expect(h.selected == ["Call the bank"])
        #expect(h.undoName == "Undo Move")
        #expect(h.tasks.count(where: { $0.sortIndex != nil }) == 1)
        h.undo()
        #expect(h.rows == ["acme/api#42 Crash on launch", "Slack message (acme)", "Call the bank"])
        h.redo()
        #expect(h.rows.first == "Call the bank")
    }

    @Test func dragTwoRowsDown() {
        var h = Harness()
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [0, 1], to: 3, $1) }
        #expect(h.rows == ["Call the bank", "acme/api#42 Crash on launch", "Slack message (acme)"])
        #expect(h.undos.count == 1)
    }

    @Test func noChangeIsNoStep() {
        var h = Harness()
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [1], to: 1, $1) }
        h.run { $0.reorder(.plain, from: [1], to: 2, $1) }
        #expect(h.undos.isEmpty)
        h.run { $0.reorder(.plain, from: [5], to: 0, $1) }
        h.run { $0.reorder(.plain, from: [0], to: 9, $1) }
        #expect(h.undos.isEmpty)
    }

    /// Dated sections: only among the tasks due the same day.
    @Test func onlyWithinTheSameDay() {
        var h = Harness()
        // Today's section: Send invoice, Review checklist, Book dentist (all due today).
        #expect(h.state.sections(h.tasks).first { $0.kind == .today }.map { $0.ids.map(h.title) }
            == ["Send November invoice", "Review launch checklist", "Book dentist"])
        h.run { $0.reorder(.today, from: [1], to: 0, $1) }
        #expect(h.state.sections(h.tasks).first { $0.kind == .today }.map { $0.ids.map(h.title) }
            == ["Review launch checklist", "Send November invoice", "Book dentist"])
        // Upcoming This Week: Draft Q1 (Fri 11), Renew insurance (Sat 12): different days, refused.
        h.show(.upcoming)
        h.run { $0.reorder(.upcoming(.thisWeek), from: [1], to: 0, $1) }
        #expect(h.rows.prefix(2) == ["Draft Q1 plan", "Renew car insurance"])
        #expect(h.undos.count == 1)
    }

    @Test func aMoveSpanningTwoDaysIsRefused() {
        var h = Harness()
        h.show(.upcoming)
        // Next Week: Follow up (14), Prepare demo (16), Submit expense (18).
        h.run { $0.reorder(.upcoming(.nextWeek), from: [0, 1], to: 3, $1) }
        #expect(h.undos.isEmpty)
    }

    @Test func notInDoneRecentlyDeletedSearchOrWithACardOpen() {
        var h = Harness()
        h.show(.done)
        let first = h.state.sections(h.tasks).first!.kind
        h.run { $0.reorder(first, from: [0], to: 1, $1) }
        h.show(.inbox)
        h.run { $0.setQuery("a", $1) }
        h.run { $0.reorder(.plain, from: [1], to: 0, $1) }
        h.run { $0.endSearch($1) }
        h.open()
        h.run { $0.reorder(.plain, from: [1], to: 0, $1) }
        #expect(h.undos.filter { $0.name == "Move" }.isEmpty)
        #expect(!h.state.canReorder)
    }

    @Test func commandOptionArrows() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        #expect(h.state.menuState(h.tasks).moveUpEnabled)
        #expect(!h.state.menuState(h.tasks).moveDownEnabled)
        h.run { $0.shift(by: -1, $1) }
        #expect(h.rows == ["acme/api#42 Crash on launch", "Call the bank", "Slack message (acme)"])
        h.run { $0.shift(by: -1, $1) }
        #expect(h.rows.first == "Call the bank")
        #expect(h.undos.count == 2)
        // At the top: nothing.
        h.run { $0.shift(by: -1, $1) }
        #expect(h.undos.count == 2)
        #expect(!h.state.menuState(h.tasks).moveUpEnabled)
        h.run { $0.shift(by: 1, $1) }
        #expect(h.rows == ["acme/api#42 Crash on launch", "Call the bank", "Slack message (acme)"])
        h.undo()
        #expect(h.rows.first == "Call the bank")
    }

    @Test func aBlockMovesTogetherButNotAScatteredSelection() {
        var h = Harness()
        h.show(.inbox)
        h.select("Slack message (acme)", "Call the bank")
        h.run { $0.shift(by: -1, $1) }
        #expect(h.rows == ["Slack message (acme)", "Call the bank", "acme/api#42 Crash on launch"])
        h.select("Slack message (acme)", "acme/api#42 Crash on launch")
        h.run { $0.shift(by: 1, $1) }
        #expect(h.undos.count == 1)
    }

    @Test func keyboardStopsAtTheDaysEdge() {
        var h = Harness()
        h.show(.upcoming)
        h.select("Renew car insurance")
        h.run { $0.shift(by: -1, $1) }
        #expect(h.undos.isEmpty)
    }

    /// A new task still lands last in its section, after moved ones.
    @Test func newTasksStillLandLast() {
        var h = Harness()
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [0], to: 3, $1) }
        h.newTask()
        h.type("Fresh")
        h.returnKey()
        #expect(h.rows.last == "Fresh")
    }

    /// Renumbering when the gap is used up keeps the order and stays undoable.
    @Test func renumberingWhenTheGapIsGone() {
        var h = Harness(seed: false)
        let t = h.clock
        h.tasks = (0..<3).map { TaskRecord(title: "T\($0)", createdAt: t, sortIndex: Double($0) * 0.00001) }
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 1, $1) }
        #expect(h.rows == ["T0", "T2", "T1"])
        #expect(h.tasks.allSatisfy { $0.sortIndex != nil })
        h.undo()
        #expect(h.rows == ["T0", "T1", "T2"])
    }

    @Test func allMirrorsTheHomesOrder() {
        var h = Harness()
        h.show(.all)
        h.run { $0.reorder(.view(.inbox), from: [2], to: 0, $1) }
        #expect(h.rows(.inbox).first == "Call the bank")
    }

    /// Review 1: undo and redo of a renumbering move select only the moved row.
    @Test func undoOfARenumberingMoveSelectsTheMovedRow() {
        var h = Harness(seed: false)
        let t = h.clock
        h.tasks = (0..<3).map { TaskRecord(title: "T\($0)", createdAt: t, sortIndex: Double($0) * 0.00001) }
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 1, $1) }
        #expect(h.tasks.allSatisfy { $0.sortIndex != nil })
        h.select("T0")
        h.undo()
        #expect(h.selected == ["T2"])
        h.redo()
        #expect(h.selected == ["T2"])
    }

    /// Review 2: a task's hand-made place goes when it leaves its group.
    @Test func leavingTheGroupForgetsThePlace() {
        var h = Harness()
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }
        #expect(h.record("Call the bank")?.sortIndex != nil)
        // To Anytime: it lands last there (alone here), by creation time.
        h.select("Call the bank")
        h.move()
        #expect(h.record("Call the bank")?.sortIndex == nil)
        h.undo()
        #expect(h.record("Call the bank")?.sortIndex != nil)
        // A date: last among today's tasks (user decision 2026-12-15).
        h.select("Call the bank")
        h.dueToday()
        #expect(h.state.sections(h.tasks, view: .today).first { $0.kind == .today }?.ids.last == h.id("Call the bank"))
        h.undo()
        #expect(h.rows(.inbox).first == "Call the bank")
        // Recover.
        h.select("Call the bank")
        h.delete()
        h.show(.deleted)
        h.select("Call the bank")
        h.recover()
        #expect(h.rows(.inbox).last == "Call the bank")
    }

    @Test func rescheduleLandsLastToo() {
        var h = Harness(seed: false)
        let t = h.clock
        h.tasks = [TaskRecord(title: "Late", due: h.day(2026, 12, 8), createdAt: t - 100, sortIndex: 3),
                   TaskRecord(title: "Today's", due: h.day(2026, 12, 10), createdAt: t)]
        h.reschedule()
        #expect(h.state.sections(h.tasks).first { $0.kind == .today }?.ids.map(h.title) == ["Today's", "Late"])
    }

    /// Review 3: a block moved to the end stays above a task created a second later.
    @Test func aBlockMovedToTheEndStaysBeforeANewTask() {
        var h = Harness(seed: false)
        let t = h.clock
        h.tasks = (0..<3).map { TaskRecord(title: "T\($0)", createdAt: t + Double($0)) }
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [0, 1], to: 3, $1) }
        #expect(h.rows == ["T2", "T0", "T1"])
        h.tasks.append(TaskRecord(title: "New", createdAt: t + 3))
        #expect(h.rows == ["T2", "T0", "T1", "New"])
    }

    /// Review 5: each guard on its own.
    @Test func twoDaysInOneMoveAreRefused() {
        var h = Harness(seed: false)
        let t = h.clock
        let d14 = h.day(2026, 12, 14), d16 = h.day(2026, 12, 16)
        h.tasks = [TaskRecord(title: "A", due: d14, createdAt: t), TaskRecord(title: "B", due: d14, createdAt: t + 1),
                   TaskRecord(title: "C", due: d16, createdAt: t + 2)]
        h.show(.upcoming)
        // B (14) and C (16) to the top, beside A (14): refused for the two days.
        h.run { $0.reorder(.upcoming(.nextWeek), from: [1, 2], to: 0, $1) }
        #expect(h.undos.isEmpty)
        #expect(h.rows == ["A", "B", "C"])
    }

    @Test func aScatteredSelectionDoesNotMove() {
        var h = Harness(numbered: 4)
        h.show(.inbox)
        h.select("Task 2", "Task 4")
        h.run { $0.shift(by: -1, $1) }
        #expect(h.undos.isEmpty)
    }

    @Test func aSelectionInTwoSectionsDoesNotMove() {
        var h = Harness()
        h.select("Send November invoice", "Reply to landlord about renewal")
        h.run { $0.shift(by: 1, $1) }
        #expect(h.undos.isEmpty)
    }

    @Test func eachPlaceWithNoOrderOnItsOwn() {
        var h = Harness()
        #expect(h.state.canReorder)
        h.show(.done)
        #expect(!h.state.canReorder)
        h.show(.deleted)
        #expect(!h.state.canReorder)
        h.show(.inbox)
        #expect(h.state.canReorder)
        h.run { $0.setQuery("bank", $1) }
        #expect(!h.state.canReorder)
        h.run { $0.endSearch($1) }
        h.popover()
        #expect(!h.state.canReorder)
        h.state.datePopoverID = nil
        h.open()
        #expect(!h.state.canReorder)
        #expect(!MenuState(popover: true, canMoveUp: true).moveUpEnabled)
        #expect(!MenuState(confirming: true, canMoveDown: true).moveDownEnabled)
        #expect(MenuState(canMoveUp: true).moveUpEnabled)
    }

    @Test func searchFollowsTheHandMadeOrder() {
        var h = Harness()
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }
        h.run { $0.setQuery("a", $1) }
        let undated = h.rows.filter { ["Call the bank", "acme/api#42 Crash on launch", "Slack message (acme)"].contains($0) }
        #expect(undated.first == "Call the bank")
    }

    @Test func dryRunsSayWhetherADropMovesAnything() {
        var h = Harness()
        h.show(.inbox)
        #expect(h.state.wouldReorder(.plain, from: [2], to: 0, h.tasks))
        #expect(!h.state.wouldReorder(.plain, from: [1], to: 1, h.tasks))
        h.show(.upcoming)
        #expect(!h.state.wouldReorder(.upcoming(.thisWeek), from: [1], to: 0, h.tasks))
        let bank = h.id("Call the bank")
        #expect(h.state.wouldMove([bank], to: .anytime, h.tasks))
        #expect(!h.state.wouldMove([bank], to: .inbox, h.tasks))
        #expect(h.undos.isEmpty)
    }
}
