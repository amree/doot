import Foundation
import Testing
@testable import DootCore

// The status popover and copy (1.1, the Linear shortcuts round, DECISIONS 2026-12-14).

@MainActor @Suite struct StatusPopoverListStateTests {
    @Test func opensOnTheSelectionAndPicksForAllOfIt() {
        var h = Harness()
        h.select("Send November invoice", "Review launch checklist")
        h.state.openStatusPopover(nil, h.tasks)
        #expect(h.state.statusPopoverID == h.id("Send November invoice"))
        #expect(h.state.popoverOpen)
        #expect(!h.state.menuState(h.tasks).taskItemsEnabled)
        #expect(StatusPopoverState(current: h.state.statusTargets(h.tasks)).picked == .todo)
        h.run { [clock = h.clock] in $0.pickStatus(.inProgress, now: clock, $1) }
        #expect(h.state.statusPopoverID == nil)
        #expect(h.statusOf("Send November invoice") == .inProgress)
        #expect(h.statusOf("Review launch checklist") == .inProgress)
        #expect(h.undos.count == 1)
        #expect(h.undoName == "Undo Mark as In Progress")
        h.undo()
        #expect(h.statusOf("Review launch checklist") == .todo)
    }

    @Test func aRowOrTheCardNamesItsTask() {
        var h = Harness()
        h.state.openStatusPopover(h.id("Review launch checklist"), h.tasks)
        #expect(h.selected == ["Review launch checklist"])
        h.run { [clock = h.clock] in $0.pickStatus(.done, now: clock, $1) }
        #expect(h.statusOf("Review launch checklist") == .done)
        h.open("Send November invoice")
        h.state.openStatusPopover(nil, h.tasks)
        #expect(h.state.statusPopoverID == h.id("Send November invoice"))
        h.run { [clock = h.clock] in $0.pickStatus(.done, now: clock, $1) }
        #expect(h.statusOf("Send November invoice") == .done)
        #expect(h.state.editingID == h.id("Send November invoice"))
    }

    @Test func onePopoverAtATimeAndNoneOnADeletedTask() {
        var h = Harness()
        h.select("Send November invoice")
        h.popover()
        h.state.openStatusPopover(nil, h.tasks)
        #expect(h.state.datePopoverID == nil)
        h.state.openLinkPopover(nil, h.tasks)
        #expect(h.state.statusPopoverID == nil)
        h.state.linkPopoverID = nil
        h.delete()
        h.show(.deleted)
        h.select("Send November invoice")
        h.state.openStatusPopover(nil, h.tasks)
        #expect(h.state.statusPopoverID == nil)
    }

    @Test func viewChangeClosesIt() {
        var h = Harness()
        h.state.openStatusPopover(nil, h.tasks)
        #expect(h.state.statusPopoverID != nil)
        h.show(.inbox)
        #expect(h.state.statusPopoverID == nil)
    }
}

@MainActor @Suite struct CopyTests {
    @Test func titlesWithTheirLinksInListOrder() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank", "acme/api#42 Crash on launch")
        #expect(h.state.copyText(h.tasks) == "acme/api#42 Crash on launch\nhttps://github.com/acme/api/issues/42\nCall the bank")
        #expect(h.state.copyLinkText(h.tasks) == "https://github.com/acme/api/issues/42")
        #expect(h.state.menuState(h.tasks).copyLinkEnabled)
        h.select("Call the bank")
        #expect(h.state.copyText(h.tasks) == "Call the bank")
        #expect(h.state.copyLinkText(h.tasks) == nil)
        #expect(!h.state.menuState(h.tasks).copyLinkEnabled)
        h.state.selection = []
        #expect(h.state.copyText(h.tasks) == nil)
    }
}
