import Foundation
import Testing
@testable import DootCore

// The main window's commands, undo and selection rules, as the drive
// scripts used to check them in the app (scripts/check, before the M4.5
// test refactor). "Seed" is the canvas's sample tasks, today Thursday 10 Dec.

@MainActor @Suite struct ListStateNavigationTests {
    @Test func startsInTodayWithTheFirstRowSelected() {
        let h = Harness()
        #expect(h.state.view == .today)
        #expect(h.sections == [.inProgress, .overdue, .today])
        #expect(h.selected == ["ENG-482 Fix webhook retry"])
        #expect(h.counts == [3, 4, 10])
    }

    @Test func showRemembersSelectionPerView() {
        var h = Harness()
        h.down(2)
        #expect(h.selected == ["Send November invoice"])
        h.show(.inbox)
        #expect(h.selected == ["acme/api#42 Crash on launch"])
        h.show(.today)
        #expect(h.selected == ["Send November invoice"])
        #expect(h.undos.isEmpty)
    }

    @Test func showSelectsFirstRowOfEachView() {
        var h = Harness()
        h.show(.upcoming)
        #expect(h.selected == ["Draft Q1 plan"])
        #expect(h.rows.count == 10)
        #expect(!h.rows.contains("Send November invoice"))
        h.show(.done)
        #expect(h.selected == ["Book dentist"])
    }

    @Test func showFallsBackToFirstRowWhenRememberedRowIsGone() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.show(.today)
        h.tasks.removeAll { $0.title == "Call the bank" }
        h.show(.inbox)
        #expect(h.selected == ["acme/api#42 Crash on launch"])
    }

    @Test func showCommitsOpenCardAndClosesPopover() {
        var h = Harness()
        h.down(2)
        h.open()
        h.type(" x")
        h.popover()
        #expect(h.state.datePopoverID == h.id("Send November invoice"))
        h.show(.inbox)
        #expect(h.editing == nil)
        #expect(h.state.datePopoverID == nil)
        #expect(h.record("Send November invoice x") != nil)
        #expect(h.undoName == "Undo Edit Title")
    }

    @Test func showSameViewDoesNothing() {
        var h = Harness()
        h.open()
        h.show(.today)
        #expect(h.editing == "ENG-482 Fix webhook retry")
    }

    @Test func moveSelectionClampsAtEnds() {
        var h = Harness()
        h.show(.inbox)
        h.up()
        #expect(h.selected == ["acme/api#42 Crash on launch"])
        h.down(5)
        #expect(h.selected == ["Call the bank"])
    }

    @Test func dayChangeDropsDoneRowsAndClearsKept() {
        var h = Harness()
        h.down(2)
        h.space()
        #expect(h.statusOf("Send November invoice") == .done)
        #expect(h.counts == [3, 3, 10])
        h.select("ENG-482 Fix webhook retry")
        h.space()
        #expect(h.state.keptInProgress == [h.id("ENG-482 Fix webhook retry")])
        h.dayChanged(2026, 12, 11)
        #expect(!h.rows.contains("Send November invoice"))
        #expect(!h.rows.contains("Book dentist"))
        #expect(!h.rows.contains("ENG-482 Fix webhook retry"))
        #expect(h.state.keptInProgress.isEmpty)
        #expect(h.sections == [.overdue, .today])
        #expect(h.counts == [3, 3, 9])
    }

    @Test func dayChangeMovesTomorrowIntoTodayAndShiftsUpcomingRanges() {
        var h = Harness()
        h.down(2)
        h.space()
        h.dayChanged(2026, 12, 11)
        #expect(h.sections == [.inProgress, .overdue, .today])
        #expect(h.counts == [3, 4, 9])
        #expect(h.rows.contains("Draft Q1 plan"))
        h.show(.upcoming)
        #expect(!h.rows.contains("Draft Q1 plan"))
        #expect(h.sections.first == .upcoming(.thisWeek))
        #expect(ViewRules.rangeLabel(.thisWeek, now: h.state.today, calendar: h.cal) == "12 – 13 Dec")
        h.show(.done)
        #expect(h.rows.count == 4)
    }

    @Test func dayChangeOnSameDayIsNoOp() {
        var h = Harness()
        h.space()
        let before = h.state
        h.clock = h.cal.at(2026, 12, 10, 23)
        h.state.dayChanged(now: h.clock, h.tasks)
        #expect(h.state == before)
    }

    @Test func dayChangeReselectsWhenSelectedRowLeaves() {
        var h = Harness()
        h.select("Book dentist")
        h.dayChanged(2026, 12, 11)
        #expect(h.selected == ["ENG-482 Fix webhook retry"])
    }

    @Test func viewOrderWraps() {
        #expect(ViewKind.deleted.next(by: 1) == .inbox)
        #expect(ViewKind.inbox.next(by: -1) == .deleted)
        #expect(ViewKind.done.next(by: -1) == .anytime)
    }
}

@MainActor @Suite struct ListStateNewTaskTests {
    @Test func newTaskDueTodayInToday() {
        var h = Harness()
        h.newTask()
        #expect(h.editing == "")
        h.type("Write report")
        h.returnKey()
        #expect(h.due("Write report") == "2026-12-10")
        #expect(h.selected == ["Write report"])
    }

    @Test func newTaskDueTomorrowInUpcoming() {
        var h = Harness()
        h.show(.upcoming)
        h.newTask()
        h.type("Plan party")
        h.returnKey()
        #expect(h.due("Plan party") == "2026-12-11")
        #expect(h.state.view == .upcoming)
        #expect(h.selected == ["Plan party"])
        #expect(h.rows.count == 11)
    }

    @Test func newTaskUndatedInInbox() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Sort mail")
        h.returnKey()
        #expect(h.due("Sort mail") == nil)
        #expect(h.rows.last == "Sort mail")
    }

    @Test func newTaskInDoneSwitchesToInbox() {
        var h = Harness()
        h.show(.done)
        h.newTask()
        #expect(h.state.view == .inbox)
        h.type("Sort mail")
        h.returnKey()
        #expect(h.due("Sort mail") == nil)
        #expect(h.rows.count == 4)
        #expect(h.counts == [4, 4, 10])
    }

    @Test func newTaskSelectsAndOpensInA30RowList() {
        var h = Harness(numbered: 30)
        h.show(.inbox)
        h.newTask()
        let id = h.state.editingID
        #expect(id != nil)
        #expect(h.state.selection == [id!])
        #expect(h.state.rows(h.tasks).last == id)
        #expect(h.rows.count == 31)
        #expect(h.state.editor?.isNew == true)
    }

    @Test func newTaskReadsADateAndStaysInPlace() {
        // User report: "call bank fri" via ⌘N stayed in the Inbox, words and all.
        // User decision (M5): saved, it stays in the Inbox, grey with its
        // date, until the view changes; then it is in Upcoming.
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("call bank fri")
        #expect(h.state.editor?.draft?.chipText == "Fri 11 Dec")
        h.returnKey()
        #expect(h.due("call bank") == "2026-12-11")
        #expect(h.state.view == .inbox)
        #expect(h.selected == ["call bank"])
        #expect(h.state.isKeptInPlace(h.id("call bank")))
        #expect(h.counts == [4, 4, 10])
        #expect(h.undoName == "Undo New Task")
        h.show(.today)
        h.show(.inbox)
        #expect(!h.rows.contains("call bank"))
        #expect(h.rows(.upcoming).contains("call bank"))
        #expect(!h.state.isKeptInPlace(h.id("call bank")))
    }

    @Test func keptNewTaskLeavesAtTheDayChange() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("call bank fri")
        h.returnKey()
        h.dayChanged(2026, 12, 11)
        #expect(!h.rows.contains("call bank"))
    }

    @Test func undoOfAKeptNewTaskRemovesIt() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("call bank fri")
        h.returnKey()
        h.undo()
        #expect(h.record("call bank") == nil)
        #expect(h.state.view == .inbox)
    }

    @Test func newTaskInItsOwnViewIsNotKept() {
        var h = Harness()
        h.newTask()
        h.type("milk")
        h.returnKey()
        #expect(!h.state.isKeptInPlace(h.id("milk")))
    }

    @Test func newTaskOrdinalAndNextYear() {
        var h = Harness()
        h.newTask()
        h.type("Do something on 1st of January next year")
        h.returnKey()
        #expect(h.due("Do something") == "2027-01-01")
    }

    @Test func newTaskWithoutADateKeepsTheViewsAndCollapsesSpaces() {
        var h = Harness()
        h.newTask()
        h.type("  Buy   milk ")
        h.returnKey()
        #expect(h.due("Buy milk") == "2026-12-10")
        #expect(h.state.view == .today)
    }

    @Test func removedChipKeepsTheWordsAndTheViewsDate() {
        var h = Harness()
        h.newTask()
        h.type("Friday notes")
        h.removeDate()
        #expect(h.state.editor?.draft?.match == nil)
        h.returnKey()
        #expect(h.due("Friday notes") == "2026-12-10")
    }

    @Test func leavingTheViewSavesTheDateWithoutFollowing() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("call fri")
        h.show(.today)
        #expect(h.state.view == .today)
        #expect(h.due("call") == "2026-12-11")
    }

    @Test func dateGivenToTheOpenNewCardIsKept() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("milk")
        h.dueToday()
        // Since the pills review: the card's draft takes it, the card stays.
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 10))
        h.returnKey()
        #expect(h.due("milk") == "2026-12-10")
    }

    @Test func editingAnExistingTitleDoesNotReadDates() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.type(" fri")
        h.returnKey()
        #expect(h.record("acme/api#42 Crash on launch fri")?.due == nil)
    }

    @Test func undoOfDiscardBringsBackTheWholeDraft() {
        // Refactor review: undo restores the removed chip too, not just the text.
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Friday notes")
        h.removeDate()
        h.esc()
        h.undo()
        #expect(h.editing == "Friday notes")
        #expect(h.state.editor?.draft?.match == nil)
        h.returnKey()
        #expect(h.due("Friday notes") == nil)
    }

    @Test func newTaskHintsAreThePanels() {
        var h = Harness()
        h.newTask()
        // ⌘N in Today: the date pill shows Today, so ⌫ removes it (pills review).
        #expect(h.state.editor?.draft?.hints.map(\.label) == ["Remove date", "Note", "Close"])
        h.show(.inbox)
        h.newTask()
        #expect(h.state.editor?.draft?.hints.map(\.label) == ["Note", "Close"])
        h.show(.today)
        h.newTask()
        h.type("call fri")
        #expect(h.state.editor?.draft?.hints.map(\.label) == ["Remove date", "Save", "Save and add another", "Note", "Discard"])
    }

    @Test func newTaskWhileEditingCommitsPreviousTitleFirst() {
        var h = Harness()
        h.down(2)
        h.open()
        h.type(" x")
        h.newTask()
        #expect(h.record("Send November invoice x") != nil)
        #expect(h.undoName == "Undo Edit Title")
        #expect(h.editing == "")
        #expect(h.state.editor?.isNew == true)
        h.type("Next")
        h.returnKey()
        #expect(h.due("Next") == "2026-12-10")
    }

    @Test func newTaskSavedRegistersUndoNewTask() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Pick up jacket k")
        #expect(h.editing == "Pick up jacket k")
        h.returnKey()
        #expect(h.selected == ["Pick up jacket k"])
        #expect(h.undoName == "Undo New Task")
        h.undo()
        #expect(h.record("Pick up jacket k") == nil)
        #expect(h.redoName == "Redo New Task")
        h.redo()
        #expect(h.record("Pick up jacket k") != nil)
        #expect(h.selected == ["Pick up jacket k"])
    }

    @Test func blankNewTaskOnReturnIsDeletedWithNoUndoAndSelectsNeighbour() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("   ")
        h.returnKey()
        #expect(h.rows.count == 3)
        #expect(h.undos.isEmpty)
        #expect(h.selected == ["Call the bank"])
    }

    @Test func undoNewTaskFromOtherViewLeavesViewAndSelection() {
        var h = Harness()
        h.newTask()
        h.type("Made in Today")
        h.returnKey()
        h.show(.inbox)
        h.select("Slack message (acme)")
        h.undo()
        #expect(h.state.view == .inbox)
        #expect(h.selected == ["Slack message (acme)"])
        #expect(!h.rows(.today).contains("Made in Today"))
    }
}

@MainActor @Suite struct ListStateEditorTests {
    @Test func returnOnUnchangedTitleAddsNoUndo() {
        var h = Harness()
        h.open()
        h.returnKey()
        #expect(h.editing == nil)
        #expect(h.undos.isEmpty)
    }

    @Test func returnOnEditedTitleTrimsAndIsNamedEditTitle() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.type(" now  ")
        h.returnKey()
        #expect(h.record("acme/api#42 Crash on launch now") != nil)
        #expect(h.undoName == "Undo Edit Title")
        h.undo()
        #expect(h.record("acme/api#42 Crash on launch") != nil)
        #expect(h.selected == ["acme/api#42 Crash on launch"])
    }

    @Test func returnOnEmptiedExistingTitleKeepsOldTitle() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.setDraft("  ")
        h.returnKey()
        #expect(h.record("acme/api#42 Crash on launch") != nil)
        #expect(h.undos.isEmpty)
    }

    @Test func escOnUntouchedCardClosesWithNoUndo() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        #expect(h.editing == "acme/api#42 Crash on launch")
        h.esc()
        #expect(h.editing == nil)
        #expect(h.selected == ["acme/api#42 Crash on launch"])
        #expect(h.undos.isEmpty)
    }

    @Test func escAfterStatusChangeInCardKeepsStatus() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.space()
        h.esc()
        #expect(h.editing == nil)
        #expect(h.statusOf("acme/api#42 Crash on launch") == .done)
        #expect(h.undoName == "Undo Mark as Done")
    }

    func escAfterTyping() -> Harness {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.type(" in prod")
        #expect(h.editing == "acme/api#42 Crash on launch in prod")
        h.esc()
        return h
    }

    @Test func escOnExistingTitleRevertsNamedRevertTitle() {
        let h = escAfterTyping()
        #expect(h.editing == nil)
        #expect(h.record("acme/api#42 Crash on launch") != nil)
        #expect(h.record("acme/api#42 Crash on launch in prod") == nil)
        #expect(h.selected == ["acme/api#42 Crash on launch"])
        #expect(h.undoName == "Undo Revert Title")
        #expect(h.last.changes.isEmpty)
    }

    @Test func undoPutsTypedTitleBack() {
        var h = escAfterTyping()
        h.undo()
        #expect(h.record("acme/api#42 Crash on launch in prod") != nil)
        #expect(h.selected == ["acme/api#42 Crash on launch in prod"])
        #expect(h.redoName == "Redo Revert Title")
    }

    @Test func redoRevertsAgain() {
        var h = escAfterTyping()
        h.undo()
        h.redo()
        #expect(h.record("acme/api#42 Crash on launch") != nil)
        #expect(h.undoName == "Undo Revert Title")
    }

    @Test func escOnEmptiedExistingTitleAddsNoStep() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.setDraft("")
        h.esc()
        #expect(h.record("acme/api#42 Crash on launch") != nil)
        #expect(h.undos.isEmpty)
    }

    @Test func escOnEmptyNewTaskDiscardsWithNoUndo() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.esc()
        #expect(h.editing == nil)
        #expect(h.rows.count == 3)
        #expect(h.undos.isEmpty)
    }

    func discardedBuyMilk() -> Harness {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Buy milk")
        h.esc()
        return h
    }

    @Test func escOnNewTaskWithTextDiscardsNamedDiscardNewTask() {
        let h = discardedBuyMilk()
        #expect(h.editing == nil)
        #expect(h.record("Buy milk") == nil)
        #expect(h.rows.count == 3)
        #expect(h.undoName == "Undo Discard New Task")
    }

    @Test func undoDiscardReopensNewWithTextAndOpenCardNextTurn() {
        var h = discardedBuyMilk()
        let step = h.undos.last!
        let effect = h.state.perform(step, h.tasks)
        let id = h.state.selection.first!
        #expect(h.state.editor == nil)
        #expect(effect.reopen?.id == id)
        #expect(effect.reopen?.draft?.text == "Buy milk")
        #expect(effect.changes.count == 1)
        guard case .insert(let r) = effect.changes.first else { Issue.record("not an insert"); return }
        #expect(r.title == "")
        h.undo()
        #expect(h.editing == "Buy milk")
        #expect(h.state.editor?.isNew == true)
        #expect(h.redoName == "Redo Discard New Task")
    }

    @Test func reopenedNewTaskEscDiscardsAgainAndUndoRestoresAgain() {
        var h = discardedBuyMilk()
        h.undo()
        h.esc()
        #expect(h.rows.count == 3)
        #expect(h.undoName == "Undo Discard New Task")
        h.undo()
        #expect(h.editing == "Buy milk")
    }

    @Test func redoOfReopenedNewTaskDiscardsIt() {
        var h = discardedBuyMilk()
        h.undo()
        h.redo()
        #expect(h.editing == nil)
        #expect(h.rows.count == 3)
        #expect(h.undoName == "Undo Discard New Task")
    }

    @Test func reopenedNewTaskReturnSavesNamedNewTask() {
        var h = discardedBuyMilk()
        h.undo()
        h.type(" and eggs")
        h.returnKey()
        #expect(h.editing == nil)
        #expect(h.statusOf("Buy milk and eggs") == .todo)
        #expect(h.undoName == "Undo New Task")
        #expect(h.rows.count == 4)
    }

    // The quit hook and closing the window call `closeEditor` (review M1, must-fix 2).

    @Test func quitWithNewTitleOpenKeepsTitle() {
        var h = Harness()
        h.newTask()
        h.type("Buy milk")
        h.closeQuietly()
        #expect(h.statusOf("Buy milk") == .todo)
        #expect(!h.tasks.contains { $0.title.isEmpty })
    }

    @Test func quitWithBlankNewTaskLeavesNoRow() {
        var h = Harness()
        h.newTask()
        h.closeQuietly()
        #expect(h.tasks.count == 20)
        #expect(!h.tasks.contains { $0.title.isEmpty })
    }

    @Test func quitWithEditedTitleKeepsEdit() {
        var h = Harness()
        h.open()
        h.type(" EDITED")
        h.closeQuietly()
        #expect(h.record("ENG-482 Fix webhook retry EDITED") != nil)
    }

    @Test func listStateReportsWhatTheMenusNeed() {
        var h = Harness()
        #expect(h.state.menuState(h.tasks) == MenuState(selected: 1, hasOverdue: true, view: .today, hasLink: true))
        h.open()
        #expect(h.state.menuState(h.tasks).editing)
    }

    /// Changed 2026-12-14 (review of the link fixes): the card reopened
    /// after the edit is untouched, so its field follows what undo puts
    /// back, and Return keeps the undone title (it used to commit the edit
    /// again). A field typed in keeps its typing: the next test.
    @Test func undoWhileCardIsOpenUntouchedFieldFollows() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.type(" a")
        h.returnKey()
        h.open()
        h.undo()
        #expect(h.record("acme/api#42 Crash on launch") != nil)
        #expect(h.editing == "acme/api#42 Crash on launch")
        h.returnKey()
        #expect(h.record("acme/api#42 Crash on launch") != nil)
        #expect(h.redoName == "Redo Edit Title")
    }

    @Test func undoWhileCardIsOpenThenReturnKeepsTheTypedTitle() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.type(" a")
        h.returnKey()
        h.open()
        h.type("b")
        h.undo()
        #expect(h.record("acme/api#42 Crash on launch") != nil)
        #expect(h.editing == "acme/api#42 Crash on launch ab")
        h.returnKey()
        #expect(h.record("acme/api#42 Crash on launch ab") != nil)
        #expect(h.undoName == "Undo Edit Title")
    }

    @Test func openTaskOpensSelectedRowWithItsTitle() {
        var h = Harness()
        h.down(3)
        h.open()
        #expect(h.editing == "Review launch checklist")
        #expect(h.state.editor?.isNew == false)
        #expect(h.state.menuState(h.tasks).closeEnabled)
    }
}

@MainActor @Suite struct ListStateDeleteTests {
    @Test func deleteSelectsNextThenPreviousNamedDeleteTask() {
        var h = Harness()
        h.show(.inbox)
        h.delete()
        #expect(h.isDeleted("acme/api#42 Crash on launch"))
        #expect(h.selected == ["Slack message (acme)"])
        #expect(h.undoName == "Undo Delete Task")
        h.select("Call the bank")
        h.delete()
        #expect(h.selected == ["Slack message (acme)"])
    }

    @Test func deleteSeveralIsNamedDeleteNTasks() {
        var h = Harness()
        h.show(.inbox)
        h.select("acme/api#42 Crash on launch", "Slack message (acme)")
        h.delete()
        #expect(h.rows == ["Call the bank"])
        #expect(h.undoName == "Undo Delete 2 Tasks")
        h.undo()
        #expect(h.rows.count == 3)
        #expect(h.selected == ["acme/api#42 Crash on launch", "Slack message (acme)"])
    }

    @Test func deleteWhileNewTaskOpenDiscardsWithNoUndo() {
        var h = Harness()
        h.show(.inbox)
        h.delete()
        h.newTask()
        h.type("throwaway")
        h.delete()
        #expect(h.record("throwaway") == nil)
        #expect(h.editing == nil)
        #expect(h.undoName == "Undo Delete Task")
        #expect(h.undos.count == 1)
    }

    @Test func contextMenuDeleteWhileNewTaskOpenDeletesRequestedRow() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Keep me")
        h.select("Slack message (acme)")
        h.delete()
        #expect(h.isDeleted("Slack message (acme)"))
        #expect(h.record("Keep me") != nil)
        #expect(h.undoName == "Undo Delete Task")
        h.undo()
        #expect(h.record("Slack message (acme)") != nil)
        #expect(h.record("Keep me") == nil)
    }

    @Test func undoDeleteRestoresEveryFieldAndSelects() {
        var h = Harness()
        h.down()
        let before = h.record("Reply to landlord about renewal")!
        h.delete()
        #expect(h.isDeleted("Reply to landlord about renewal"))
        h.undo()
        #expect(h.record("Reply to landlord about renewal") == before)
        #expect(h.selected == ["Reply to landlord about renewal"])
        #expect(h.redoName == "Redo Delete Task")
        h.redo()
        #expect(h.isDeleted("Reply to landlord about renewal"))
    }

    @Test func undoDeleteFromTodaySwitchesToInboxAndSelects() {
        var h = Harness()
        h.show(.inbox)
        h.delete()
        h.show(.today)
        h.undo()
        #expect(h.state.view == .inbox)
        #expect(h.selected == ["acme/api#42 Crash on launch"])
    }

    @Test func undoDeleteOfDoneTaskSelectsIt() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.space()
        h.delete()
        #expect(h.selected == ["Slack message (acme)"])
        h.undo()
        #expect(h.statusOf("Call the bank") == .done)
        #expect(h.selected == ["Call the bank"])
    }

    @Test func deleteWithNothingSelectedDoesNothing() {
        var h = Harness(seed: false)
        h.delete()
        #expect(h.last == ListEffect())
    }
}

@MainActor @Suite struct ListStateStatusTests {
    @Test func pTogglesInProgressAndUndoRedoSelect() {
        var h = Harness()
        h.down()
        h.p()
        #expect(h.statusOf("Reply to landlord about renewal") == .inProgress)
        #expect(h.sections == [.inProgress, .today])
        #expect(h.selected == ["Reply to landlord about renewal"])
        #expect(h.undoName == "Undo Mark as In Progress")
        h.p()
        #expect(h.statusOf("Reply to landlord about renewal") == .todo)
        #expect(h.sections == [.inProgress, .overdue, .today])
        h.status(.todo)
        #expect(h.undoName == "Undo Mark as Todo")
        #expect(h.undos.count == 2)
        h.select("ENG-482 Fix webhook retry")
        h.p()
        #expect(h.statusOf("ENG-482 Fix webhook retry") == .todo)
        #expect(h.sections == [.overdue, .today])
        #expect(h.selected == ["ENG-482 Fix webhook retry"])
        h.undo()
        #expect(h.statusOf("ENG-482 Fix webhook retry") == .inProgress)
        #expect(h.selected == ["ENG-482 Fix webhook retry"])
        h.redo()
        #expect(h.statusOf("ENG-482 Fix webhook retry") == .todo)
    }

    @Test func doneTaskStaysInPlaceAndUndoSelectsIt() {
        var h = Harness()
        h.down()
        h.status(.done)
        #expect(h.sections == [.inProgress, .overdue, .today])
        #expect(h.counts == [3, 3, 10])
        h.space()
        #expect(h.statusOf("Reply to landlord about renewal") == .todo)
        h.undo()
        #expect(h.statusOf("Reply to landlord about renewal") == .done)
        #expect(h.selected == ["Reply to landlord about renewal"])
    }

    @Test func toggleDoneOnMixedSelectionMarksAllDone() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.space()
        h.selectAll()
        h.space()
        #expect(h.rows.allSatisfy { h.statusOf($0) == .done })
        h.space()
        #expect(h.rows.allSatisfy { h.statusOf($0) == .todo })
    }

    @Test func undoSelectsOnlyRowsItChanged() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.space()
        h.selectAll()
        h.space()
        h.undo()
        #expect(h.statusOf("acme/api#42 Crash on launch") == .todo)
        #expect(h.statusOf("Call the bank") == .done)
        #expect(h.selected == ["acme/api#42 Crash on launch", "Slack message (acme)"])
    }

    @Test func setStatusWithNoChangeAddsNoStep() {
        var h = Harness()
        h.status(.inProgress)
        #expect(h.undos.isEmpty)
        #expect(h.last.changes.isEmpty)
    }

    func startedFollowUpInToday() -> Harness {
        var h = Harness()
        h.show(.upcoming)
        h.down(2)
        #expect(h.selected == ["Follow up on API thread"])
        h.p()
        h.show(.today)
        h.select("Follow up on API thread")
        return h
    }

    @Test func pInUpcomingKeepsRowInPlace() {
        var h = Harness()
        h.show(.upcoming)
        h.down(2)
        h.p()
        #expect(h.statusOf("Follow up on API thread") == .inProgress)
        #expect(h.rows.contains("Follow up on API thread"))
        #expect(h.selected == ["Follow up on API thread"])
        #expect(h.state.keptInPlace == [h.id("Follow up on API thread")])
        #expect(h.counts == [3, 4, 10])
    }

    @Test func secondPTogglesTheSameRowBack() {
        // Review M4.5 should-fix 2: P twice used to start the next row too.
        var h = Harness()
        h.show(.inbox)
        h.p()
        h.p()
        #expect(h.statusOf("acme/api#42 Crash on launch") == .todo)
        #expect(h.statusOf("Slack message (acme)") == .todo)
        #expect(h.selected == ["acme/api#42 Crash on launch"])
        #expect(h.state.keptInPlace.isEmpty)
    }

    @Test func startedRowMovesToTodayWhenTheViewChanges() {
        var h = Harness()
        h.show(.inbox)
        h.p()
        h.show(.today)
        #expect(h.section(of: "acme/api#42 Crash on launch") == .inProgress)
        h.show(.inbox)
        #expect(!h.rows.contains("acme/api#42 Crash on launch"))
        #expect(h.counts == [2, 5, 10])
    }

    @Test func startedRowMovesToTodayWhenTheDayEnds() {
        var h = Harness()
        h.show(.inbox)
        h.p()
        h.dayChanged(2026, 12, 11)
        #expect(!h.rows.contains("acme/api#42 Crash on launch"))
        #expect(h.state.keptInPlace.isEmpty)
    }

    @Test func undoOfStartRestoresPlaceAndRedoKeepsItInPlace() {
        var h = Harness()
        h.show(.upcoming)
        h.p()
        h.undo()
        #expect(h.statusOf("Draft Q1 plan") == .todo)
        #expect(h.state.keptInPlace.isEmpty)
        h.redo()
        #expect(h.statusOf("Draft Q1 plan") == .inProgress)
        #expect(h.state.view == .upcoming)
        #expect(h.rows.contains("Draft Q1 plan"))
    }

    @Test func spaceTwiceOnStartedRowInPlaceLeavesItAsItWas() {
        var h = Harness()
        h.show(.inbox)
        h.p()
        h.space()
        #expect(h.statusOf("acme/api#42 Crash on launch") == .done)
        #expect(h.rows.contains("acme/api#42 Crash on launch"))
        h.space()
        #expect(h.statusOf("acme/api#42 Crash on launch") == .inProgress)
        #expect(h.rows.contains("acme/api#42 Crash on launch"))
        #expect(h.selected == ["acme/api#42 Crash on launch"])
    }

    @Test func undoAfterStartingInUpcomingDoesNotLoseTheRow() {
        // Review M4.5 should-fix 1, second case: P in Upcoming, then in Today
        // Space; undo twice; Space again must not hide the row.
        var h = Harness()
        h.show(.upcoming)
        h.p()
        h.show(.today)
        h.select("Draft Q1 plan")
        h.space()
        h.undo()
        h.undo()
        #expect(h.statusOf("Draft Q1 plan") == .todo)
        #expect(h.state.view == .upcoming)
        #expect(h.rows.contains("Draft Q1 plan"))
        h.select("Draft Q1 plan")
        h.space()
        #expect(h.statusOf("Draft Q1 plan") == .done)
        #expect(h.rows.contains("Draft Q1 plan"))
    }

    @Test func doneFromInProgressInTodayStaysInPlace() {
        var h = startedFollowUpInToday()
        h.space()
        #expect(h.statusOf("Follow up on API thread") == .done)
        #expect(h.selected == ["Follow up on API thread"])
        #expect(h.section(of: "Follow up on API thread") == .inProgress)
        #expect(h.sections == [.inProgress, .overdue, .today])
    }

    @Test func secondSpaceReturnsToInProgress() {
        var h = startedFollowUpInToday()
        h.space()
        h.space()
        #expect(h.statusOf("Follow up on API thread") == .inProgress)
        #expect(h.selected == ["Follow up on API thread"])
        #expect(h.statusOf("Reply to landlord about renewal") == .todo)
    }

    @Test func undoDoneFromInProgressRestoresKeptFlag() {
        var h = startedFollowUpInToday()
        h.space()
        h.space()
        h.undo()
        #expect(h.statusOf("Follow up on API thread") == .done)
        #expect(h.state.view == .today)
        #expect(h.section(of: "Follow up on API thread") == .inProgress)
    }

    @Test func keptFlagClearsWhenTaskLeavesDone() {
        var h = startedFollowUpInToday()
        h.space()
        #expect(h.state.keptInProgress == [h.id("Follow up on API thread")])
        h.status(.todo)
        #expect(h.state.keptInProgress.isEmpty)
        #expect(h.statusOf("Follow up on API thread") == .todo)
    }

    @Test func commandsIgnoreSelectedTasksOutsideTheView() {
        var h = Harness()
        h.state.selection = [h.id("Call the bank"), h.id("Send November invoice")]
        h.space()
        #expect(h.statusOf("Call the bank") == .todo)
        #expect(h.statusOf("Send November invoice") == .done)
    }

    @Test func toggleDoneWithCardOpenKeepsCardAndMakesTwoSteps() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.type(" x")
        h.space()
        #expect(h.editing == "acme/api#42 Crash on launch x")
        #expect(h.statusOf("acme/api#42 Crash on launch") == .done)
        #expect(h.undoName == "Undo Mark as Done")
        h.returnKey()
        #expect(h.statusOf("acme/api#42 Crash on launch x") == .done)
        #expect(h.undoName == "Undo Edit Title")
        h.undo()
        #expect(h.statusOf("acme/api#42 Crash on launch") == .done)
        #expect(h.undoName == "Undo Mark as Done")
        h.undo()
        #expect(h.statusOf("acme/api#42 Crash on launch") == .todo)
    }

    @Test func statusChangeKeepingRowKeepsCardOpen() {
        var h = Harness()
        h.down(3)
        h.open()
        h.type(" v2")
        h.p()
        #expect(h.statusOf("Review launch checklist") == .inProgress)
        #expect(h.editing == "Review launch checklist v2")
        #expect(h.undoName == "Undo Mark as In Progress")
        h.status(.todo)
        #expect(h.statusOf("Review launch checklist") == .todo)
        #expect(h.editing == "Review launch checklist v2")
    }

    @Test func statusFromContextMenuTargetsGivenRows() {
        var h = Harness()
        h.status(.inProgress, ["Prepare demo for sprint review", "Call the bank"])
        #expect(h.statusOf("Call the bank") == .inProgress)
        #expect(h.selected == ["ENG-482 Fix webhook retry"])
        #expect(h.counts == [2, 6, 9])
    }

    @Test func startingFromCardInInboxKeepsCardOpen() {
        var h = Harness()
        h.show(.inbox)
        h.open()
        h.type(" now")
        h.p()
        #expect(h.editing == "acme/api#42 Crash on launch now")
        #expect(h.statusOf("acme/api#42 Crash on launch") == .inProgress)
        #expect(h.undoName == "Undo Mark as In Progress")
    }
}

@MainActor @Suite struct ListStateDateTests {
    @Test func dueTodayFromInboxLeavesViewAndSelectsNext() {
        var h = Harness()
        h.show(.inbox)
        h.dueToday()
        #expect(h.due("acme/api#42 Crash on launch") == "2026-12-10")
        #expect(!h.rows.contains("acme/api#42 Crash on launch"))
        #expect(h.selected == ["Slack message (acme)"])
        #expect(h.undoName == "Undo Set Date")
        #expect(h.counts == [2, 5, 10])
    }

    @Test func dueTomorrowOnLastRowEmptiesViewThenUndoReselects() {
        var h = Harness()
        h.show(.inbox)
        h.dueToday()
        h.dueToday()
        #expect(h.selected == ["Call the bank"])
        h.dueTomorrow()
        #expect(h.due("Call the bank") == "2026-12-11")
        #expect(h.rows.isEmpty)
        h.undo()
        #expect(h.due("Call the bank") == nil)
        #expect(h.selected == ["Call the bank"])
    }

    @Test func clearDateMovesToInboxNamedClearDate() {
        var h = Harness()
        h.down()
        h.clearDate()
        #expect(h.due("Reply to landlord about renewal") == nil)
        #expect(h.selected == ["Send November invoice"])
        #expect(h.undoName == "Undo Clear Date")
        h.undo()
        #expect(h.due("Reply to landlord about renewal") == "2026-12-08")
    }

    @Test func rescheduleOverdueIsOneStepAndUndoes() {
        var h = Harness()
        #expect(h.state.hasOverdue(h.tasks))
        h.down()
        h.reschedule()
        #expect(h.due("Reply to landlord about renewal") == "2026-12-10")
        #expect(h.sections == [.inProgress, .today])
        #expect(h.undoName == "Undo Reschedule Overdue")
        #expect(!h.state.hasOverdue(h.tasks))
        h.undo()
        #expect(h.due("Reply to landlord about renewal") == "2026-12-08")
        #expect(h.sections == [.inProgress, .overdue, .today])
        #expect(h.selected == ["Reply to landlord about renewal"])
    }

    @Test func rescheduleWithoutOverdueDoesNothing() {
        var h = Harness()
        h.reschedule()
        h.reschedule()
        #expect(h.undos.count == 1)
    }

    @Test func setDueWithinUpcomingKeepsSelection() {
        var h = Harness()
        h.down()
        h.dueTomorrow()
        h.show(.upcoming)
        // It joined Draft Q1 plan's day: last there (user decision 2026-12-15).
        #expect(h.rows.prefix(2) == ["Draft Q1 plan", "Reply to landlord about renewal"])
        h.select("Reply to landlord about renewal")
        h.popover()
        h.pick(h.day(2026, 12, 24))
        #expect(h.due("Reply to landlord about renewal") == "2026-12-24")
        #expect(h.state.view == .upcoming)
        #expect(h.selected == ["Reply to landlord about renewal"])
        #expect(h.section(of: "Reply to landlord about renewal") == .upcoming(.thisMonth))
    }

    @Test func setDueToSameDayAddsNoStep() {
        var h = Harness()
        h.down(2)
        h.dueToday()
        #expect(h.undos.isEmpty)
    }

    @Test func pickDateTargetsOpenCardNotSelection() {
        var h = Harness()
        h.show(.upcoming)
        h.down()
        h.open()
        h.select("Draft Q1 plan")
        h.popover()
        #expect(h.state.datePopoverID == h.id("Renew car insurance"))
        h.pick(h.day(2026, 12, 24))
        #expect(h.state.datePopoverID == nil)
        #expect(h.due("Renew car insurance") == "2026-12-24")
        #expect(h.due("Draft Q1 plan") == "2026-12-11")
        #expect(h.editing == "Renew car insurance")
    }

    @Test func pickDateAppliesToWholeSelection() {
        var h = Harness(numbered: 30)
        h.show(.inbox)
        h.selectAll()
        h.popover()
        h.pick(h.day(2026, 12, 11))
        #expect(h.tasks.allSatisfy { $0.due?.description == "2026-12-11" })
        #expect(h.rows.isEmpty)
        #expect(h.undos.count == 1)
    }

    @Test func popoverOnRowSelectsIt() {
        var h = Harness()
        h.popover("Send November invoice")
        #expect(h.selected == ["Send November invoice"])
        #expect(h.state.menuState(h.tasks).popover)
    }

    func cardMovedOut() -> Harness {
        var h = Harness()
        h.down(3)
        h.open()
        h.type(" v2 tp")
        h.popover()
        h.pick(h.day(2026, 12, 11))
        return h
    }

    @Test func dateChangeThatClosesCardCommitsTitleInOneStepNamedSetDate() {
        let h = cardMovedOut()
        #expect(h.editing == nil)
        #expect(h.due("Review launch checklist v2 tp") == "2026-12-11")
        #expect(!h.rows.contains("Review launch checklist v2 tp"))
        #expect(h.undoName == "Undo Set Date")
        #expect(h.undos.count == 1)
    }

    @Test func oneUndoRevertsTitleAndDate() {
        var h = cardMovedOut()
        h.show(.upcoming)
        h.undo()
        #expect(h.due("Review launch checklist") == "2026-12-10")
        #expect(h.state.view == .today)
        #expect(h.selected == ["Review launch checklist"])
        h.redo()
        #expect(h.due("Review launch checklist v2 tp") == "2026-12-11")
    }

    @Test func dateChangeKeepingRowKeepsCardOpen() {
        var h = Harness()
        h.show(.upcoming)
        h.down()
        h.open()
        h.dueTomorrow()
        #expect(h.editing == "Renew car insurance")
        #expect(h.due("Renew car insurance") == "2026-12-11")
        h.dueToday()
        #expect(h.editing == nil)
        #expect(!h.rows.contains("Renew car insurance"))
    }

    /// Changed by the pills review (2026-12-14): ⌘T on a ⌘N card is its
    /// draft's date, as a typed one; the card stays open and the step is
    /// the draft's (it used to date the record, close the card in the Inbox
    /// and undo to no task).
    @Test func dateChangeOnANewCardIsTheDrafts() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Milk")
        h.dueToday()
        #expect(h.editing == "Milk")
        #expect(h.undoName == "Undo Set Date")
        h.undo()
        #expect(h.state.editor?.draft?.pillDue == nil)
        h.redo()
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 10))
        h.returnKey()
        #expect(h.due("Milk") == "2026-12-10")
    }

    /// Was "leaves a dead step" (review M2 nit): the blank card stays open
    /// with its date, and Esc discards it.
    @Test func dateChangeOnBlankNewCardKeepsTheCard() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.dueToday()
        #expect(h.state.editor?.isNew == true)
        h.esc()
        #expect(h.tasks.count == 20)
    }

    @Test func undoDateChangeFromUpcomingReturnsToInboxAndSelects() {
        var h = Harness()
        h.show(.inbox)
        h.down()
        h.dueToday()
        h.show(.upcoming)
        h.undo()
        #expect(h.state.view == .inbox)
        #expect(h.selected == ["Slack message (acme)"])
        #expect(h.due("Slack message (acme)") == nil)
    }

    @Test func redoFromAnotherViewRevealsTask() {
        var h = Harness()
        h.show(.inbox)
        h.dueTomorrow()
        h.undo()
        h.show(.done)
        h.redo()
        #expect(h.state.view == .upcoming)
        #expect(h.selected == ["acme/api#42 Crash on launch"])
    }
}

@MainActor @Suite struct ListStateCaptureTests {
    @Test func captureLeavesViewSelectionAndUndoAlone() {
        var h = Harness()
        let before = h.state
        h.tasks.apply([ListState.capture("Buy milk", due: nil, now: h.clock)])
        #expect(h.state == before)
        #expect(h.undos.isEmpty)
        #expect(h.counts == [4, 4, 10])
    }

    @Test func undatedCaptureLandsInInbox() {
        var h = Harness()
        h.tasks.apply([ListState.capture("Buy milk", due: nil, now: h.clock)])
        #expect(h.rows(.inbox).last == "Buy milk")
    }

    @Test func datedCaptureLandsInItsDaysView() {
        var h = Harness()
        h.tasks.apply([ListState.capture("ENG-123 Fix login redirect", due: h.day(2026, 12, 11), now: h.clock)])
        #expect(h.rows(.upcoming).contains("ENG-123 Fix login redirect"))
        #expect(!h.rows(.inbox).contains("ENG-123 Fix login redirect"))
    }
}
