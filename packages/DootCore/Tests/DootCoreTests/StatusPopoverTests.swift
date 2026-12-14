import Foundation
import Testing
@testable import DootCore

// The status popover and copy (1.1, the Linear shortcuts round, DECISIONS 2026-12-14).

@MainActor @Suite struct StatusPopoverListStateTests {
    @Test func opensOnTheSelectionAndPicksForAllOfIt() {
        var h = Harness()
        h.select("Send November invoice", "Review launch checklist")
        h.statusPopover()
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
        h.statusPopover("Review launch checklist")
        #expect(h.selected == ["Review launch checklist"])
        h.run { [clock = h.clock] in $0.pickStatus(.done, now: clock, $1) }
        #expect(h.statusOf("Review launch checklist") == .done)
        h.open("Send November invoice")
        h.statusPopover()
        #expect(h.state.statusPopoverID == h.id("Send November invoice"))
        h.run { [clock = h.clock] in $0.pickStatus(.done, now: clock, $1) }
        #expect(h.statusOf("Send November invoice") == .done)
        #expect(h.state.editingID == h.id("Send November invoice"))
    }

    @Test func onePopoverAtATimeAndNoneOnADeletedTask() {
        var h = Harness()
        h.select("Send November invoice")
        h.popover()
        h.statusPopover()
        #expect(h.state.datePopoverID == nil)
        h.linkPopover()
        #expect(h.state.statusPopoverID == nil)
        h.state.linkPopoverID = nil
        h.delete()
        h.show(.deleted)
        h.select("Send November invoice")
        h.statusPopover()
        #expect(h.state.statusPopoverID == nil)
    }

    /// Review must-fix 2: ⇧⌘S on a ⌘N card opens nothing, and a popover
    /// whose row is discarded closes, so the window is never stuck.
    @Test func notOnANewTaskAndNeverStuck() {
        var h = Harness()
        h.newTask()
        h.statusPopover()
        #expect(h.state.statusPopoverID == nil)
        // Forced open on the new row, then Esc discards it: closed too.
        h.state.statusPopoverID = h.state.editingID
        h.esc()
        #expect(!h.state.popoverOpen)
        h.select("Send November invoice")
        h.statusPopover()
        h.delete()
        #expect(!h.state.popoverOpen)
    }

    @Test func anotherRowClosesTheCardFirst() {
        var h = Harness()
        h.open("Send November invoice")
        h.setDraft("Send invoice now")
        h.statusPopover("Review launch checklist")
        #expect(h.state.editingID == nil)
        #expect(h.record("Send invoice now") != nil)
        #expect(h.state.statusPopoverID == h.id("Review launch checklist"))
    }

    @Test func blockedUnderAConfirmation() {
        var h = Harness()
        h.select("Send November invoice")
        h.delete()
        _ = h.state.askEmpty(h.tasks)
        h.select("Review launch checklist")
        h.statusPopover()
        #expect(h.state.statusPopoverID == nil)
    }

    @Test func theDatePopoverClosesIt() {
        var h = Harness()
        h.statusPopover()
        h.popover()
        #expect(h.state.statusPopoverID == nil)
        #expect(h.state.datePopoverID != nil)
    }

    @Test func viewChangeClosesIt() {
        var h = Harness()
        h.statusPopover()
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
        #expect(!MenuState(popover: true, hasLink: true).copyLinkEnabled)
        #expect(!MenuState(hasLink: true, confirming: true).copyLinkEnabled)
    }

    /// Copying changes nothing, so Recently Deleted's read-only rows copy too.
    @Test func recentlyDeletedRowsCopy() {
        var h = Harness()
        h.select("Send November invoice")
        h.delete()
        h.show(.deleted)
        h.select("Send November invoice")
        #expect(h.state.copyText(h.tasks) == "Send November invoice")
    }
}
