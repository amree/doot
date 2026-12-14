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
    let t0 = Date(timeIntervalSince1970: 1_000)

    func press(_ c: String, keyCode: UInt16? = nil, other: Bool = false, isRepeat: Bool = false, editing: Bool = false,
               popover: Bool = false) -> ListKeys.Command? {
        var k = ListKeys()
        return k.press(c, keyCode: keyCode, other: other, isRepeat: isRepeat, editing: editing, popover: popover, now: t0)
    }

    /// Linear's keys (DECISIONS 2026-12-14): P is retired, S is status, C new,
    /// / search, ? shortcuts, # recover; Space, J, K, T, D, O as before.
    @Test func bareKeysMap() {
        #expect(press(" ") == .toggleDone)
        #expect(press("j") == .down)
        #expect(press("k") == .up)
        #expect(press("t") == .planToday)
        #expect(press("d") == .datePopover)
        #expect(press("o") == .openLink)
        #expect(press("s") == .statusPopover)
        #expect(press("c") == .newTask)
        #expect(press("/") == .search)
        #expect(press("p") == nil)
        // Linear's other letters stay unbound.
        for c in ["a", "i", "l", "h", "u", "f", "m", "v", "x", "e", "r"] { #expect(press(c) == nil, "\(c)") }
    }

    /// Shift is in the character typed: ⇧D is "D", the date popover; ? and
    /// # as typed; other shifted letters do nothing.
    @Test func shiftedKeys() {
        #expect(press("D") == .datePopover)
        #expect(press("?") == .shortcuts)
        #expect(press("#") == .recover)
        #expect(press("S") == nil)
        #expect(press("T") == nil)
        #expect(press("J") == nil)
    }

    /// Review: holding J or K keeps moving; a held Space, S or C does not
    /// repeat its command (swallowed), and arrows stay the list's.
    @Test func heldKeysRepeatOnlyMovement() {
        #expect(press("j", isRepeat: true) == .down)
        #expect(press("k", isRepeat: true) == .up)
        for c in [" ", "s", "c", "d", "t", "o", "g", "/"] { #expect(press(c, isRepeat: true) == .ignore, "\(c)") }
        #expect(press("a", isRepeat: true) == nil)
        #expect(press("j", isRepeat: true, editing: true) == nil)
        // A held G neither restarts nor ends the wait.
        var k = ListKeys()
        _ = k.press("g", editing: false, popover: false, now: t0)
        #expect(k.press("g", isRepeat: true, editing: false, popover: false, now: t0 + 0.3) == .ignore)
        #expect(k.press("i", editing: false, popover: false, now: t0 + 0.6) == .show(.inbox))
    }

    /// A non-Latin input source: the letter from its key's place.
    @Test func nonLatinLayoutsUseTheKeysPlace() {
        #expect(press("ы", keyCode: 1) == .statusPopover)      // S on Russian
        #expect(press("о", keyCode: 38) == .down)               // J
        #expect(press("ы") == nil)
        #expect(ListKeys.isSearchAlias(command: true, shift: false, option: false, control: false, characters: "л", keyCode: 40))
    }

    @Test func aMenuChordCancelsAWaitingG() {
        var k = ListKeys()
        _ = k.press("g", editing: false, popover: false, now: t0)
        k.cancelPrefix()
        #expect(k.press("i", editing: false, popover: false, now: t0 + 0.2) == nil)
    }

    @Test func ignoredWhileCardOrPopoverOpenOrWithModifiers() {
        for c in [" ", "s", "c", "/", "?", "#", "D", "g"] {
            #expect(press(c, editing: true) == nil)
            #expect(press(c, popover: true) == nil)
            #expect(press(c, other: true) == nil)
        }
        #expect(press("ab") == nil)
    }

    @Test func goSequences() {
        var k = ListKeys()
        #expect(k.press("g", editing: false, popover: false, now: t0) == .prefix)
        #expect(k.press("i", editing: false, popover: false, now: t0 + 0.5) == .show(.inbox))
        #expect(k.press("g", editing: false, popover: false, now: t0) == .prefix)
        #expect(k.press("e", editing: false, popover: false, now: t0 + 1) == .show(.all))
        #expect(k.press("g", editing: false, popover: false, now: t0) == .prefix)
        #expect(k.press("x", editing: false, popover: false, now: t0 + 0.2) == .show(.deleted))
        // Only those three: G T is not Today (Linear's teams).
        #expect(k.press("g", editing: false, popover: false, now: t0) == .prefix)
        #expect(k.press("t", editing: false, popover: false, now: t0 + 0.2) == .planToday)
        // Too late: I alone does nothing.
        #expect(k.press("g", editing: false, popover: false, now: t0) == .prefix)
        #expect(k.press("i", editing: false, popover: false, now: t0 + 1.5) == nil)
        // Any other key cancels it and is handled as itself.
        #expect(k.press("g", editing: false, popover: false, now: t0) == .prefix)
        #expect(k.press("j", editing: false, popover: false, now: t0 + 0.1) == .down)
        #expect(k.press("i", editing: false, popover: false, now: t0 + 0.2) == nil)
        // A card opening in between cancels it too.
        #expect(k.press("g", editing: false, popover: false, now: t0) == .prefix)
        #expect(k.press("i", editing: true, popover: false, now: t0 + 0.1) == nil)
        #expect(k.press("i", editing: false, popover: false, now: t0 + 0.2) == nil)
        #expect(k.pendingG == nil)
    }

    @Test func commandKIsSearch() {
        #expect(ListKeys.isSearchAlias(command: true, shift: false, option: false, control: false, characters: "k", keyCode: 40))
        #expect(!ListKeys.isSearchAlias(command: true, shift: true, option: false, control: false, characters: "K", keyCode: 40))
        #expect(!ListKeys.isSearchAlias(command: true, shift: false, option: true, control: false, characters: "k", keyCode: 40))
        #expect(!ListKeys.isSearchAlias(command: false, shift: false, option: false, control: false, characters: "k", keyCode: 40))
        #expect(!ListKeys.isSearchAlias(command: true, shift: false, option: false, control: true, characters: "k", keyCode: 40))
    }

    @Test func leftArrowToSidebarOnlyWhenIdle() {
        #expect(ListKeys.leftGoesToSidebar(editing: false, popover: false))
        #expect(!ListKeys.leftGoesToSidebar(editing: true, popover: false))
        #expect(!ListKeys.leftGoesToSidebar(editing: false, popover: true))
    }
}

@Suite struct StatusPopoverStateTests {
    @Test func startsOnTheSharedStatus() {
        #expect(StatusPopoverState(current: [.inProgress]).picked == .inProgress)
        #expect(StatusPopoverState(current: [.done, .done]).picked == .done)
        #expect(StatusPopoverState(current: [.todo, .done]).picked == .todo)
        #expect(StatusPopoverState(current: [.done, .todo]).picked == .todo)
        #expect(StatusPopoverState(current: []).picked == .todo)
    }

    @Test func digitsAndArrows() {
        #expect(["1", "2", "3", "4", "0", "a"].map(StatusPopoverState.status(forKey:)) == [.todo, .inProgress, .done, nil, nil, nil])
        var s = StatusPopoverState(current: [.todo])
        s.up()
        #expect(s.picked == .todo)
        s.down(); s.down(); s.down()
        #expect(s.picked == .done)
        s.up()
        #expect(s.picked == .inProgress)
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
