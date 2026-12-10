import Foundation
import Testing
@testable import DootCore

extension Harness {
    mutating func search(_ q: String) { run { $0.setQuery(q, $1) } }
    mutating func escSearch() { run { $0.endSearch($1) } }
    mutating func cmdF() { run { $0.beginSearch($1) } }
    mutating func note(_ text: String) { state.setNote(text) }
}

/// The search as the window runs it (RESEARCH Part 4, 3 and 4).
@MainActor @Suite struct ListStateSearchTests {
    @Test func resultsReplaceTheListAndSelectTheFirst() {
        var h = Harness()
        h.search("renew")
        #expect(h.state.isSearching)
        // Live by due date, then Done (none here), from every view.
        #expect(h.rows == ["Reply to landlord about renewal", "Renew car insurance", "Renew domain name", "Renew passport"])
        #expect(h.selected == ["Reply to landlord about renewal"])
        #expect(h.state.menuState(h.tasks).searching)
        #expect(!h.state.menuState(h.tasks).isChecked(.today))
    }

    @Test func typingSelectsTheFirstResultEvenIfTheRowWasAMatch() {
        var h = Harness()
        h.show(.upcoming)
        h.select("Renew domain name")
        h.search("renew")
        #expect(h.selected == ["Reply to landlord about renewal"])
        h.select("Renew passport")
        h.search("renew ")
        #expect(h.selected == ["Reply to landlord about renewal"])
    }

    @Test func theFirstCharacterClosesAnOpenCard() {
        var h = Harness()
        h.open("Call the bank")
        h.setDraft("Call the bank now")
        h.search("c")
        #expect(h.state.editor == nil)
        #expect(h.record("Call the bank now") != nil)
    }

    @Test func doneTodayStaysLiveEarlierDoneUnderDone() {
        var h = Harness()
        h.search("e")
        #expect(h.section(of: "Book dentist") == .plain)
        #expect(h.section(of: "Order new keyboard") == .done)
        #expect(h.sections == [.plain, .done])
        let done = h.state.sections(h.tasks).last!.ids.map(h.title)
        #expect(done == ["Order new keyboard", "Update résumé"])
    }

    @Test func escBringsBackTheViewAndItsRow() {
        var h = Harness()
        h.down(2)
        let before = h.selected
        h.search("bank")
        #expect(h.selected == ["Call the bank"])
        h.escSearch()
        #expect(!h.state.isSearching)
        #expect(h.state.view == .today)
        #expect(h.selected == before)
    }

    @Test func emptyingTheFieldBringsBackTheView() {
        var h = Harness()
        h.search("b")
        h.search("")
        #expect(!h.state.isSearching)
        #expect(h.rows == h.rows(.today))
    }

    @Test func spacesOnlyIsNoSearch() {
        var h = Harness()
        h.search("   ")
        #expect(!h.state.isSearching)
        #expect(h.rows == h.rows(.today))
    }

    @Test func commandsActOnResultsFromAnyView() {
        var h = Harness()
        h.search("bank")
        h.space()
        #expect(h.statusOf("Call the bank") == .done)
        // Completed today: stays in place in the results.
        #expect(h.rows == ["Call the bank"])
        h.dueTomorrow()
        #expect(h.due("Call the bank") == "2026-12-11")
        h.open()
        #expect(h.state.editingID == h.id("Call the bank"))
    }

    @Test func aViewKeyLeavesTheSearchEvenForTheSameView() {
        var h = Harness()
        h.search("renew")
        h.show(.today)
        #expect(!h.state.isSearching)
        #expect(h.state.query.isEmpty)
        #expect(h.state.view == .today)
        h.search("renew")
        h.show(.upcoming)
        #expect(h.state.view == .upcoming)
        #expect(!h.state.isSearching)
    }

    @Test func newTaskLeavesTheSearchAndAddsInTheView() {
        var h = Harness()
        h.search("renew")
        h.newTask()
        #expect(!h.state.isSearching)
        #expect(h.state.view == .today)
        #expect(h.state.editor?.isNew == true)
    }

    @Test func cmdFClosesTheCardKeepingTheTitle() {
        var h = Harness()
        h.open("Call the bank")
        h.setDraft("Call the bank today")
        h.cmdF()
        #expect(h.state.editor == nil)
        #expect(h.record("Call the bank today") != nil)
    }

    @Test func undoOfAResultStaysInTheSearch() {
        var h = Harness()
        h.search("renew car")
        h.delete()
        #expect(h.rows.isEmpty)
        h.undo()
        #expect(h.state.isSearching)
        #expect(h.selected == ["Renew car insurance"])
    }

    @Test func undoOfSomethingNotInTheResultsEndsTheSearch() {
        var h = Harness()
        h.select("Send November invoice")
        h.delete()
        h.search("renew")
        h.undo()
        #expect(!h.state.isSearching)
        #expect(h.state.view == .today)
        #expect(h.selected == ["Send November invoice"])
    }

    @Test func aRenameThatNoLongerMatchesMovesTheSelection() {
        var h = Harness()
        h.search("renew")
        h.select("Renew car insurance")
        h.open()
        h.setDraft("Car insurance")
        h.returnKey()
        #expect(!h.rows.contains("Car insurance"))
        #expect(h.selected == ["Renew domain name"])
    }

    @Test func notesAreSearched() {
        var h = Harness()
        h.open("Call the bank")
        h.note("Ask about the mortgage")
        h.returnKey()
        h.search("mortgage")
        #expect(h.rows == ["Call the bank"])
    }
}

/// The note (RESEARCH Part 5, option B) in the card and the shared draft.
@MainActor @Suite struct NoteTests {
    let cal = calendar()

    @Test func cardNoteIsSavedTrimmedAndUndone() {
        var h = Harness()
        h.open("Call the bank")
        #expect(h.state.editor?.note == "")
        h.note("  Ask for Dev\n")
        h.returnKey()
        #expect(h.record("Call the bank")?.note == "Ask for Dev")
        #expect(h.undoName == "Undo Edit Note")
        h.undo()
        #expect(h.record("Call the bank")?.note == "")
        h.redo()
        #expect(h.record("Call the bank")?.note == "Ask for Dev")
    }

    @Test func cardOpensWithTheStoredNoteAndMayEmptyIt() {
        var h = Harness()
        h.open("Call the bank")
        h.note("x")
        h.returnKey()
        h.open("Call the bank")
        #expect(h.state.editor?.note == "x")
        h.note("  ")
        h.returnKey()
        #expect(h.record("Call the bank")?.note == "")
    }

    @Test func titleAndNoteInOneStepNamedForTheTitle() {
        var h = Harness()
        h.open("Call the bank")
        h.setDraft("Call the bank at 9")
        h.note("n")
        h.returnKey()
        #expect(h.undoName == "Undo Edit Title")
        h.undo()
        #expect(h.record("Call the bank")?.note == "")
    }

    @Test func escRevertsTheNoteAndUndoPutsItBack() {
        var h = Harness()
        h.open("Call the bank")
        h.note("typed")
        h.esc()
        #expect(h.record("Call the bank")?.note == "")
        #expect(h.undoName == "Undo Revert Note")
        h.undo()
        #expect(h.record("Call the bank")?.note == "typed")
    }

    @Test func newTaskKeepsItsNote() {
        var h = Harness(seed: false)
        h.newTask()
        h.type("Call the plumber")
        h.note("Quote ref Q-2291 ")
        h.returnKey()
        #expect(h.record("Call the plumber")?.note == "Quote ref Q-2291")
    }

    @Test func newTaskWithANoteAndNoTitleIsDiscardedAndUndoBringsItBack() {
        var h = Harness(seed: false)
        h.newTask()
        h.note("just a note")
        h.returnKey()
        #expect(h.tasks.isEmpty)
        #expect(h.undoName == "Undo Discard New Task")
        h.undo()
        #expect(h.state.editor?.isNew == true)
        #expect(h.state.editor?.note == "just a note")
    }

    @Test func escOnANewTaskWithOnlyANoteCanBeUndone() {
        var h = Harness(seed: false)
        h.newTask()
        h.note("only this")
        h.esc()
        #expect(h.tasks.isEmpty)
        #expect(h.undoName == "Undo Discard New Task")
        h.undo()
        #expect(h.state.editor?.note == "only this")
    }

    @Test func discardUndoRedoUndoKeepsOneTaskWithTitleAndNote() {
        var h = Harness(seed: false)
        h.newTask()
        h.type("Call the plumber")
        h.note("Q-2291")
        h.esc()
        h.undo()
        h.redo()
        #expect(h.tasks.isEmpty)
        #expect(h.redoName == nil)
        #expect(h.undoName == "Undo Discard New Task")
        h.undo()
        #expect(h.tasks.count == 1)
        #expect(Set(h.tasks.map(\.id)).count == h.tasks.count)
        #expect(h.state.editor?.text == "Call the plumber")
        #expect(h.state.editor?.note == "Q-2291")
        h.returnKey()
        #expect(h.record("Call the plumber")?.note == "Q-2291")
    }

    @Test func deletingTheNewTaskWithANoteLeavesNoStep() {
        var h = Harness(seed: false)
        h.newTask()
        h.note("only a note")
        h.delete()
        #expect(h.tasks.isEmpty)
        #expect(h.undos.isEmpty)
    }

    @Test func addAnotherSavesTheNoteAndStartsEmpty() {
        var h = Harness(seed: false)
        h.newTask()
        h.type("A")
        h.note("note A")
        h.run { [clock = h.clock] in $0.addAnother(now: clock, $1) }
        #expect(h.record("A")?.note == "note A")
        #expect(h.state.editor?.note == "")
    }

    // MARK: The draft (panel and card)

    @Test func draftSaveCarriesTheNote() {
        var d = CaptureDraft(today: cal.at(2026, 12, 10, 9), calendar: cal)
        d.setText("Call the plumber")
        d.openNote()
        d.setNote("Ask for Dev\nThey open at 9\n")
        #expect(d.save(keepOpen: false) == .save(title: "Call the plumber", due: nil, url: nil,
                                                  note: "Ask for Dev\nThey open at 9", close: true))
        #expect(d.note == "" && !d.noteOpen)
    }

    @Test func aNoteWithoutATitleBeepsAndKeepsEverything() {
        var d = CaptureDraft(today: cal.at(2026, 12, 10, 9), calendar: cal)
        d.openNote()
        d.setNote("keep me")
        #expect(d.save(keepOpen: false) == .beep)
        #expect(d.save(keepOpen: true) == .beep)
        #expect(d.note == "keep me")
    }

    @Test func emptyNoteClosesWhenLeft() {
        var d = CaptureDraft(today: cal.at(2026, 12, 10, 9), calendar: cal)
        d.openNote()
        #expect(d.noteOpen && d.noteFocused)
        d.leaveNote()
        #expect(!d.noteOpen && !d.noteFocused)
        d.openNote()
        d.setNote("x")
        d.leaveNote()
        #expect(d.noteOpen && !d.noteFocused)
    }

    @Test func hintsInTheNoteSayCommandReturnSaves() {
        var d = CaptureDraft(today: cal.at(2026, 12, 10, 9), calendar: cal)
        d.setText("Call")
        d.openNote()
        #expect(d.hints.map { ($0.keys + [$0.label]).joined(separator: " ") }
            == ["⌘↩ Save", "⇧⌘↩ Save and add another", "⇧⇥ Title", "Esc Discard"])
    }

    @Test func escDiscardsTheNoteToo() {
        var d = CaptureDraft(today: cal.at(2026, 12, 10, 9), calendar: cal)
        d.openNote()
        d.setNote("n")
        #expect(d.discard() == "")
        #expect(d.note == "")
        #expect(d.discard() == nil)
    }

    @Test func addAnotherEmptiesTheNote() {
        var d = CaptureDraft(today: cal.at(2026, 12, 10, 9), calendar: cal)
        d.setText("A")
        d.openNote()
        d.setNote("n")
        _ = d.save(keepOpen: true)
        #expect(d.note == "" && !d.noteOpen)
    }

    @Test func captureStoresTheNote() {
        guard case .insert(let r) = ListState.capture("A", due: nil, note: "n", now: .now) else { Issue.record(); return }
        #expect(r.note == "n")
    }
}
