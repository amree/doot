import Foundation
import Testing
@testable import DootCore

@Suite struct CaptureKeysTests {
    func action(_ chars: String?, keyCode: UInt16 = 99, shift: Bool = false, option: Bool = false,
                control: Bool = false) -> CaptureKeys.Action? {
        CaptureKeys.action(command: true, shift: shift, option: option, control: control, characters: chars, keyCode: keyCode)
    }

    @Test(arguments: ["n", "1", "3", "k", "t", "}", ",", "w", "q"])
    func mainWindowCommandsGoToField(key: String) {
        #expect(action(key) == .toField)
        #expect(action(key, shift: true) == .toField)
        #expect(action(key, option: true) == .toField)
    }

    @Test func pasteboardAndUndoSentAsActions() {
        #expect(action("x") == .send("cut:"))
        #expect(action("c") == .send("copy:"))
        #expect(action("v") == .paste)
        #expect(action("a") == .send("selectAll:"))
        #expect(action("z") == .send("undo:"))
        #expect(action("Z", shift: true) == .send("redo:"))
        #expect(action("v", shift: true) == .toField)
    }

    @Test func cmdReturnSaves() {
        // Linear touch 1: ⌘↩ is Return in the panel.
        #expect(action("\r", keyCode: 36) == .save)
        // ⇧⌘↩ saves and adds another (RESEARCH Part 5, 3), from the note too.
        #expect(action("\r", keyCode: 36, shift: true) == .saveAndAddAnother)
        #expect(action("\r", keyCode: 36, option: true) == .toField)
    }

    @Test func cmdDeleteMatchesU7FAndU8() {
        #expect(action("\u{7f}") == .send("deleteToBeginningOfLine:"))
        #expect(action("\u{8}") == .send("deleteToBeginningOfLine:"))
    }

    @Test func ctrlCmdSpaceOpensCharacterPalette() {
        #expect(action(" ", control: true) == .send("orderFrontCharacterPalette:"))
        #expect(action(" ") == .toField)
    }

    @Test func nonLatinCharactersFallBackToKeyCode() {
        #expect(CaptureKeys.key(characters: "ф", keyCode: 9) == "v")
        #expect(action("ч", keyCode: 8) == .send("copy:"))
        #expect(action("я", keyCode: 6) == .send("undo:"))
        #expect(action("ё", keyCode: 50) == .toField)
    }

    @Test func nonCommandKeyReturnsNil() {
        #expect(CaptureKeys.action(command: false, characters: "v", keyCode: 9) == nil)
    }
}

@Suite struct ListKeysTests {
    @Test func bareKeysMap() {
        let map = ListKeys.keys.map { ListKeys.command($0, shiftOnly: true, editing: false, popover: false) }
        #expect(map == [.toggleDone, .down, .up, .toggleInProgress, .dueToday, .datePopover, .openLink])
    }

    @Test func ignoredWhileCardOpen() {
        #expect(ListKeys.keys.allSatisfy { ListKeys.command($0, shiftOnly: true, editing: true, popover: false) == nil })
    }

    @Test func ignoredWhilePopoverOpen() {
        #expect(ListKeys.keys.allSatisfy { ListKeys.command($0, shiftOnly: true, editing: false, popover: true) == nil })
    }

    @Test func modifierOtherThanShiftIgnored() {
        #expect(ListKeys.command("j", shiftOnly: false, editing: false, popover: false) == nil)
    }

    @Test func leftArrowToSidebarOnlyWhenIdle() {
        #expect(ListKeys.leftGoesToSidebar(editing: false, popover: false))
        #expect(!ListKeys.leftGoesToSidebar(editing: true, popover: false))
        #expect(!ListKeys.leftGoesToSidebar(editing: false, popover: true))
    }
}

@Suite struct FieldOwnsTests {
    /// User report 2026-12-10: ⌘⌫ in a card's title or note clears the line,
    /// never deletes the task; the panel's rule, shared.
    @Test func commandDeleteBelongsToTheField() {
        #expect(CaptureKeys.fieldOwns(command: true, characters: "\u{7f}", keyCode: 51))
        #expect(CaptureKeys.fieldOwns(command: true, characters: "\u{8}", keyCode: 51))
        #expect(CaptureKeys.action(command: true, characters: "\u{7f}", keyCode: 51) == .send("deleteToBeginningOfLine:"))
    }

    @Test func otherKeysAreNotTheFieldsHere() {
        #expect(!CaptureKeys.fieldOwns(command: false, characters: "\u{7f}", keyCode: 51))
        #expect(!CaptureKeys.fieldOwns(command: true, characters: "t", keyCode: 17))
        #expect(!CaptureKeys.fieldOwns(command: true, characters: "\r", keyCode: 36))
    }
}

@Suite struct MenuStateTests {
    @Test func taskItemsOffWithNoSelectionAndNoCard() {
        #expect(!MenuState().taskItemsEnabled)
        #expect(!MenuState().deleteEnabled)
    }

    @Test func taskItemsOnWithSelectionOrCardOpen() {
        #expect(MenuState(selected: 1).taskItemsEnabled)
        #expect(MenuState(editing: true).taskItemsEnabled)
    }

    @Test func deleteAndTaskItemsOffWhilePopoverOpen() {
        let s = MenuState(selected: 1, editing: true, hasOverdue: true, popover: true)
        #expect(!s.taskItemsEnabled)
        #expect(!s.deleteEnabled)
        #expect(!s.rescheduleEnabled)
    }

    @Test func rescheduleOffWithoutOverdue() {
        #expect(!MenuState(selected: 1).rescheduleEnabled)
        #expect(MenuState(hasOverdue: true).rescheduleEnabled)
    }

    @Test func openOnlyWithOneSelectedAndNoCard() {
        #expect(MenuState(selected: 1).openEnabled)
        #expect(!MenuState(selected: 0).openEnabled)
        #expect(!MenuState(selected: 2).openEnabled)
        #expect(!MenuState(selected: 1, editing: true).openEnabled)
    }

    @Test func closeOnlyWhileEditing() {
        #expect(MenuState(editing: true).closeEnabled)
        #expect(!MenuState(selected: 1).closeEnabled)
    }
}

@Suite struct DraftKeysTests {
    @Test func titleToNote() {
        // ↓ puts the cursor at the start of the note, Tab where it was left.
        #expect(DraftKeys.fromTitle("moveDown:", shift: false) == .toNote(atStart: true))
        #expect(DraftKeys.fromTitle("insertTab:", shift: false) == .toNote(atStart: false))
        // ⇧Tab and the field's own keys (⇧↓ selects, ↑, Return) stay in the field.
        #expect(DraftKeys.fromTitle("insertTab:", shift: true) == nil)
        #expect(DraftKeys.fromTitle("moveDownAndModifySelection:", shift: true) == nil)
        #expect(DraftKeys.fromTitle("moveUp:", shift: false) == nil)
        #expect(DraftKeys.fromTitle("insertNewline:", shift: false) == nil)
    }

    @Test func arrowsWaitWhileAnInputMethodComposes() {
        // Marked text (an input method mid-word) keeps its own arrows.
        #expect(DraftKeys.fromTitle("moveDown:", shift: false, composing: true) == nil)
        #expect(DraftKeys.fromNote("moveUp:", shift: false, empty: false, onFirstLine: true, composing: true) == nil)
        // Tab still leaves.
        #expect(DraftKeys.fromTitle("insertTab:", shift: false, composing: true) == .toNote(atStart: false))
    }

    @Test func noteToTitle() {
        let up = { (first: Bool, empty: Bool) in DraftKeys.fromNote("moveUp:", shift: false, empty: empty, onFirstLine: first) }
        // ↑ leaves only from the first line; below it, it moves up in the note.
        #expect(up(true, false) == .toTitle)
        #expect(up(false, false) == nil)
        #expect(DraftKeys.fromNote("insertBacktab:", shift: true, empty: false, onFirstLine: false) == .toTitle)
        // Some ⇧Tab events arrive as Tab with Shift held.
        #expect(DraftKeys.fromNote("insertTab:", shift: true, empty: false, onFirstLine: false) == .toTitle)
        #expect(DraftKeys.fromNote("insertTab:", shift: false, empty: false, onFirstLine: true) == .stay)
        #expect(DraftKeys.fromNote("deleteBackward:", shift: false, empty: true, onFirstLine: true) == .toTitle)
        #expect(DraftKeys.fromNote("deleteBackward:", shift: false, empty: false, onFirstLine: true) == nil)
        #expect(DraftKeys.fromNote("moveDown:", shift: false, empty: false, onFirstLine: true) == nil)
        #expect(DraftKeys.fromNote("moveUpAndModifySelection:", shift: true, empty: false, onFirstLine: true) == nil)
    }
}
