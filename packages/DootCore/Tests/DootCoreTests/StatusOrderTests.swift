import Foundation
import Testing
@testable import DootCore

/// User decision 2026-12-15: a status change that moves a task to another
/// section clears its hand-made place (it lands last there); one that leaves
/// it in its section keeps it. A row kept in place loses it when it leaves.
@MainActor @Suite struct StatusOrderTests {
    func todaySection(_ h: Harness) -> [String] {
        h.state.sections(h.tasks).first { $0.kind == .today }.map { $0.ids.map(h.title) } ?? []
    }

    @Test func startingInTodayLandsLastInInProgress() {
        var h = Harness()
        h.run { $0.reorder(.today, from: [1], to: 0, $1) }          // Review checklist to the top
        #expect(h.record("Review launch checklist")?.sortIndex != nil)
        h.select("Review launch checklist")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        #expect(h.state.sections(h.tasks).first { $0.kind == .inProgress }?.ids.last == h.id("Review launch checklist"))
        h.undo()
        #expect(h.record("Review launch checklist")?.sortIndex != nil)
        #expect(todaySection(h).first == "Review launch checklist")
    }

    @Test func backToTodoLandsLastInItsHome() {
        var h = Harness()
        h.select("Send November invoice")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.run { $0.reorder(.inProgress, from: [1], to: 0, $1) }       // to the top of In progress
        #expect(h.record("Send November invoice")?.sortIndex != nil)
        h.select("Send November invoice")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        // Last in Today's Today section, though it was created first.
        #expect(todaySection(h).last == "Send November invoice")
    }

    @Test func doneInPlaceKeepsThePlace() {
        var h = Harness()
        h.run { $0.reorder(.today, from: [1], to: 0, $1) }
        h.select("Review launch checklist")
        h.space()
        #expect(h.statusOf("Review launch checklist") == .done)
        #expect(h.record("Review launch checklist")?.sortIndex != nil)
        #expect(todaySection(h).first == "Review launch checklist")
    }

    @Test func aRowKeptInPlaceLosesItWhenItLeaves() {
        var h = Harness()
        // An undated task already In progress, created after Call the bank:
        // by creation time Call the bank would come first; landing last, after.
        h.tasks.append(TaskRecord(title: "Sibling", status: .inProgress, createdAt: h.clock))
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }           // Call the bank to the top
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        // Still here, in its place.
        #expect(h.rows.first == "Call the bank")
        #expect(h.record("Call the bank")?.sortIndex != nil)
        h.show(.today)
        #expect(h.state.sections(h.tasks).first { $0.kind == .inProgress }?.ids.last == h.id("Call the bank"))
    }

    @Test func aRowKeptInPlaceLosesItAtTheDayChange() {
        var h = Harness()
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        let key = h.record("Call the bank")?.sortIndex
        h.dayChanged(2026, 12, 11)
        #expect(h.record("Call the bank")?.sortIndex != key)
        h.show(.today)
        #expect(h.state.sections(h.tasks).first { $0.kind == .inProgress }?.ids.last == h.id("Call the bank"))
    }

    @Test func undoBeforeLeavingKeepsThePlace() {
        var h = Harness()
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.undo()
        h.show(.today)
        h.show(.inbox)
        #expect(h.record("Call the bank")?.sortIndex != nil)
        #expect(h.rows.first == "Call the bank")
    }

    /// Review must-fix 1: toggled back while kept in place, it keeps its place.
    @Test func toggledBackWhileKeptKeepsItsPlace() {
        var h = Harness()
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }
        let key = h.record("Call the bank")?.sortIndex
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        #expect(h.record("Call the bank")?.sortIndex == key)
        #expect(h.rows.first == "Call the bank")
        h.show(.today)
        h.show(.inbox)
        #expect(h.rows.first == "Call the bank")
    }

    @Test func toggledBackInUpcomingKeepsItsPlace() {
        var h = Harness(seed: false)
        let t = h.clock
        let fri = h.day(2026, 12, 11)
        h.tasks = [TaskRecord(title: "A", due: fri, createdAt: t), TaskRecord(title: "B", due: fri, createdAt: t + 1)]
        h.show(.upcoming)
        h.run { $0.reorder(.upcoming(.thisWeek), from: [1], to: 0, $1) }
        h.select("B")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.show(.today)
        h.show(.upcoming)
        #expect(h.rows == ["B", "A"])
    }

    /// Review 2: the place to forget is read when the row leaves, so undo and redo carry it.
    @Test func startUndoRedoLeave() {
        var h = Harness()
        h.tasks.append(TaskRecord(title: "Sibling", status: .inProgress, createdAt: h.clock))
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.undo()
        h.redo()
        h.show(.today)
        #expect(h.state.sections(h.tasks).first { $0.kind == .inProgress }?.ids.last == h.id("Call the bank"))
    }

    @Test func startRenameUndoRenameLeave() {
        var h = Harness()
        h.tasks.append(TaskRecord(title: "Sibling", status: .inProgress, createdAt: h.clock))
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.open("Call the bank")
        h.setDraft("Call the bank now")
        h.returnKey()
        h.undo()
        h.show(.today)
        #expect(h.state.sections(h.tasks).first { $0.kind == .inProgress }?.ids.last == h.id("Call the bank"))
    }

    @Test func startRenameLeaveUndoRename() {
        var h = Harness()
        h.tasks.append(TaskRecord(title: "Sibling", status: .inProgress, createdAt: h.clock))
        h.show(.inbox)
        h.run { $0.reorder(.plain, from: [2], to: 0, $1) }
        h.select("Call the bank")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.open("Call the bank")
        h.setDraft("Call the bank now")
        h.returnKey()
        h.show(.today)
        h.undo()
        #expect(h.record("Call the bank")?.status == .inProgress)
        #expect(h.state.sections(h.tasks).first { $0.kind == .inProgress }?.ids.last == h.id("Call the bank"))
    }

    /// Review 3: several rows moved together keep their order, keys apart.
    @Test func severalRowsLandLastInTheirOrder() {
        var h = Harness()
        h.show(.inbox)
        h.selectAll()
        h.move()
        let keys = h.rows(.anytime).compactMap { h.record($0)?.orderKey }
        #expect(Set(keys).count == 3)
        #expect(h.rows(.anytime) == ["acme/api#42 Crash on launch", "Slack message (acme)", "Call the bank"])
    }

    @Test func doneFromInProgressKeepsTheKey() {
        var h = Harness()
        h.select("ENG-482 Fix webhook retry")
        let key = h.record("ENG-482 Fix webhook retry")?.sortIndex
        h.space()
        #expect(h.record("ENG-482 Fix webhook retry")?.sortIndex == key)
    }

    /// Review 4: planning lands last too.
    @Test func planningLandsLast() {
        var h = Harness()
        h.show(.inbox)
        h.select("acme/api#42 Crash on launch")
        h.run { $0.togglePlanToday(nil, $1) }
        h.select("Slack message (acme)")
        h.run { $0.togglePlanToday(nil, $1) }
        let today = h.state.sections(h.tasks, view: .today).first { $0.kind == .today }?.ids.map(h.title) ?? []
        #expect(today.suffix(2) == ["acme/api#42 Crash on launch", "Slack message (acme)"])
    }
}
