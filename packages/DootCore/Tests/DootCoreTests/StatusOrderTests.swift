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
}
