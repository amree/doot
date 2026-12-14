import Foundation
import Testing
@testable import DootCore

// The Fable review of the keys fixes and the pills (2026-12-14).

@MainActor @Suite struct PillsReviewTests {
    /// Must-fix 1: a status set on a ⌘N card by ⌥⌘1–⌥⌘3 or its circle is
    /// the draft's too, so the save keeps it.
    @Test func statusByMenuOrCircleOnANewCardIsSaved() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Started one")
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }   // ⌥⌘2
        #expect(h.state.editor?.draft?.status == .inProgress)
        h.returnKey()
        #expect(h.statusOf("Started one") == .inProgress)

        h.newTask()
        h.type("Done one")
        let id = h.state.editingID!
        h.run { [clock = h.clock] in $0.toggleDone([id], now: clock, $1) }       // the circle
        #expect(h.state.editor?.draft?.status == .done)
        h.returnKey()
        #expect(h.statusOf("Done one") == .done)

        h.newTask()
        h.type("Todo one")
        h.run { [clock = h.clock] in $0.setStatus(.inProgress, nil, now: clock, $1) }
        h.run { [clock = h.clock] in $0.setStatus(.todo, nil, now: clock, $1) }     // ⌥⌘1
        h.returnKey()
        #expect(h.statusOf("Todo one") == .todo)
    }

    /// Should-fix 3: the draft is the truth for a ⌘N card's date.
    @Test func commandTThenTheDatePillsXInAll() {
        var h = Harness()
        h.show(.all)
        h.newTask()
        h.type("Pay rent")
        h.dueToday()
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 10))
        h.removeDate()
        #expect(h.state.editor?.draft?.pillDue == nil)
        h.returnKey()
        #expect(h.due("Pay rent") == nil)
    }

    @Test func undoOfSetDateOnANewCardPutsTheDraftBack() {
        var h = Harness()
        h.show(.all)
        h.newTask()
        h.type("Pay rent")
        h.dueToday()
        h.undo()
        #expect(h.state.editor?.draft?.pillDue == nil)
        h.returnKey()
        #expect(h.due("Pay rent") == nil)
    }

    /// A date picked on the pill survives the undo of a status change.
    @Test func undoOfStatusKeepsThePickedDate() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Pay rent")
        h.popover()
        h.pick(h.day(2026, 12, 14))
        h.run { [clock = h.clock] in $0.toggleInProgress(nil, now: clock, $1) }
        h.undo()
        #expect(h.state.editor?.draft?.status == .todo)
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 14))
    }

    /// Should-fix 8: the date popover on another row closes the ⌘N card, so
    /// the pick dates that row, not the card.
    @Test func datePopoverOnAnotherRowClosesTheNewCard() {
        var h = Harness()
        h.newTask()
        h.type("Draft")
        h.popover("Review launch checklist")
        #expect(h.state.editingID == nil)
        #expect(h.record("Draft") != nil)
        h.pick(h.day(2026, 12, 14))
        #expect(h.due("Review launch checklist") == "2026-12-14")
        #expect(h.due("Draft") == "2026-12-10")
    }

    /// The pin: on the card's own date popover the pick is the draft's only
    /// (one undo step; the record waits for the save).
    @Test func theCardsOwnDatePopoverIsTheDrafts() {
        var h = Harness()
        h.show(.upcoming)
        h.newTask()
        h.popover()
        #expect(h.state.datePopoverID == h.state.editingID)
        h.pick(h.day(2026, 12, 20))
        #expect(h.undoName == "Undo Set Date")
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 20))
    }

    /// Should-fix 9, coordinator decision: ⇧Return keeps a picked or typed
    /// date; not the status, not the link, and an emptied pill starts from
    /// the view's day again.
    @Test func whatAddAnotherKeeps() {
        var h = Harness()
        h.show(.today)
        h.newTask()
        h.type("First")
        h.popover()
        h.pick(h.day(2026, 12, 14))
        h.run { [clock = h.clock] in $0.pickStatus(.inProgress, now: clock, $1) }
        _ = h.state.setDraftLink(URL(string: "https://example.com/a"))
        h.run { [clock = h.clock] in $0.addAnother(now: clock, $1) }
        #expect(h.statusOf("First") == .inProgress)
        let next = h.state.editor?.draft
        #expect(next?.pillDue == h.day(2026, 12, 14))
        #expect(next?.status == .todo)
        #expect(next?.link == nil)
        h.type("Second")
        h.removeDate()
        h.removeDate()
        h.run { [clock = h.clock] in $0.addAnother(now: clock, $1) }
        #expect(h.due("Second") == nil)
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 10))
    }
}

/// Click-fix review must-fix 1: undo on a ⌘N card never wipes a date or
/// status picked on a pill or typed; every way of setting them is the draft's.
@MainActor @Suite struct NewCardUndoTests {
    @Test func pillDateThenCommandTThenUndo() {
        var h = Harness()
        h.show(.all)
        h.newTask()
        h.type("Pay rent")
        h.popover()
        h.pick(h.day(2026, 12, 14))
        h.dueToday()
        h.undo()
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 14))
    }

    @Test func typedDateThenCommandTThenUndoReadsItAgain() {
        var h = Harness()
        h.show(.all)
        h.newTask()
        h.type("Pay rent mon")
        let monday = h.day(2026, 12, 14)
        #expect(h.state.editor?.draft?.pillDue == monday)
        h.dueToday()
        #expect(h.state.editor?.draft?.match == nil)
        h.undo()
        #expect(h.state.editor?.draft?.pillDue == monday)
        #expect(h.state.editor?.draft?.match != nil)
    }

    @Test func pillStatusThenDoneThenUndo() {
        var h = Harness()
        h.show(.all)
        h.newTask()
        h.type("Pay rent")
        h.statusPopover()
        h.run { [clock = h.clock] in $0.pickStatus(.inProgress, now: clock, $1) }
        h.run { [clock = h.clock] in $0.toggleDone(nil, now: clock, $1) }      // ⌥⌘3
        #expect(h.state.editor?.draft?.status == .done)
        h.undo()
        #expect(h.state.editor?.draft?.status == .inProgress)
    }

    /// In Today the record's day was already today: ⌘T on "x mon" still
    /// makes a step, and its undo gives Monday back.
    @Test func commandTInTodayIsAStep() {
        var h = Harness()
        h.newTask()
        h.type("x mon")
        h.dueToday()
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 10))
        #expect(h.undoName == "Undo Set Date")
        h.undo()
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 14))
    }

    /// Esc, then ⌘Z reopens the card with its date, and ⌘Z again undoes the date on it.
    @Test func undoAfterEscReopensThenUndoesTheDate() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Milk")
        h.dueToday()
        h.esc()
        h.undo()
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 10))
        h.undo()
        #expect(h.state.editor?.draft?.pillDue == nil)
        #expect(h.editing == "Milk")
    }
}

@MainActor @Suite struct DraftReviewTests {
    let cal = calendar()
    var now: Date { cal.at(2026, 12, 10, 9) }
    var today: CalendarDay { CalendarDay(year: 2026, month: 12, day: 10) }
    var friday: CalendarDay { CalendarDay(year: 2026, month: 12, day: 11) }
    func draft(_ due: CalendarDay? = nil) -> CaptureDraft { CaptureDraft(today: now, calendar: cal, defaultDue: due) }

    /// Should-fix 4: a second link through the pill replaces the first's title.
    @Test func aNewLinkReplacesTheOldAutoTitle() {
        var d = draft()
        _ = d.setLink(URL(string: "https://github.com/acme/api/issues/42"))
        #expect(d.text == "acme/api#42")
        _ = d.setLink(URL(string: "https://github.com/acme/web/pull/7"))
        #expect(d.text == "acme/web#7")
        // A title the user edited stays.
        d.setText("Review the fix")
        _ = d.setLink(URL(string: "https://github.com/acme/api/issues/42"))
        #expect(d.text == "Review the fix")
    }

    /// Should-fix 5: the view's day in the pill is a chip for ⌫ and the hint.
    @Test func theDefaultDayIsRemovable() {
        var d = draft(today)
        #expect(d.hasChip)
        d.removeLastChip()
        #expect(d.pillDue == nil)
        #expect(!d.hasChip)
    }

    @Test func clearDateSetsNoDateEvenOverATypedPhrase() {
        var d = draft(today)
        d.setDate(nil)
        #expect(d.pillDue == nil)
        d = draft(today)
        d.setText("call fri")
        d.setDate(nil)
        #expect(d.pillDue == nil)
        #expect(d.text == "call fri")
    }

    @Test func setDateAndClearForgetTheEmptiedPill() {
        var d = draft(today)
        d.removeDate()
        #expect(d.pillDue == nil)
        d.setDate(friday)
        d.removeDate()
        #expect(d.pillDue == today)
        d.removeDate()
        d.clear()
        #expect(d.pillDue == today)
    }

    @Test func pickingAStatusEndsAdded() {
        var d = draft()
        d.setText("One")
        _ = d.save(keepOpen: true)
        #expect(d.added == "One")
        d.setStatus(.done)
        #expect(d.added == nil)
    }
}

@MainActor @Suite struct ListStateReviewMutantTests {
    @Test func statusTargetsOnADraft() {
        var h = Harness()
        h.newTask()
        h.run { [clock = h.clock] in $0.pickStatus(.done, now: clock, $1) }
        #expect(h.state.statusTargets(h.tasks) == [.done])
    }

    /// The undo-title rule trims: a field differing only by spaces is untouched.
    @Test func undoTitleRuleTrims() {
        var h = Harness()
        h.open("Send November invoice")
        h.linkPopover()
        h.run { $0.setLink(URL(string: "https://example.com/x")!, title: "Invoice page", $1) }
        h.setDraft("Invoice page ")
        h.undo()
        #expect(h.editing == "Send November invoice")
    }
}

@Suite struct KeysReviewTests {
    let t0 = Date(timeIntervalSince1970: 1_000)
    func press(_ c: String, keyCode: UInt16? = nil, other: Bool = false, isRepeat: Bool = false) -> ListKeys.Command? {
        var k = ListKeys()
        return k.press(c, keyCode: keyCode, other: other, isRepeat: isRepeat, editing: false, popover: false, now: t0)
    }

    @Test func heldCommandJIsNotMovement() {
        #expect(press("j", other: true, isRepeat: true) == nil)
    }

    @Test func aLatinLayoutKeepsItsCharacters() {
        // An ASCII character wins over the key's place (keyCode 1 is S).
        #expect(press("j", keyCode: 1) == .down)
    }

    @Test func shiftedNonLatinLettersDoNothingButD() {
        #expect(press("Ы", keyCode: 1) == nil)
        #expect(press("В", keyCode: 2) == .datePopover)
    }

    @Test func linkAliasIsControlOnly() {
        #expect(!ListKeys.isLinkAlias(command: false, shift: true, option: false, control: true, characters: "L", keyCode: 37))
        #expect(!ListKeys.isLinkAlias(command: false, shift: false, option: true, control: true, characters: "l", keyCode: 37))
    }

    /// Must-fix 2: in a capture-panel pill's popover the panel's rule
    /// applies; ⌘↩ and ⇧⌘↩ do nothing there.
    @Test func chordsInAPillPopover() {
        let a = { (c: String, code: UInt16, shift: Bool) in
            CaptureKeys.inPillPopover(CaptureKeys.action(command: true, shift: shift, characters: c, keyCode: code))
        }
        #expect(a("v", 9, false) == .paste)
        #expect(a("z", 6, false) == .send("undo:"))
        #expect(a("\r", 36, false) == nil)
        #expect(a("\r", 36, true) == nil)
        #expect(a("n", 45, false) == .toField)
        #expect(a("1", 18, false) == .toField)
    }
}
