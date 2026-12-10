import Foundation
import Testing
@testable import DootCore

@Suite struct TitleDraftTests {
    let id = UUID()

    func draft(_ typed: String) -> TitleDraft {
        var d = TitleDraft(id: id, title: "")
        d.text = typed
        return d
    }

    @Test func opensWithTheTitle() {
        #expect(TitleDraft(id: id, title: "Call the bank").text == "Call the bank")
    }

    @Test func commitTrimsWhitespace() {
        #expect(draft("  Call the bank \n").commit(current: "Call") == .rename("Call the bank"))
    }

    @Test func commitUnchangedTitleIsKeep() {
        #expect(draft("Call the bank ").commit(current: "Call the bank") == .keep)
    }

    @Test func commitEmptiedTitleIsKeep() {
        #expect(draft("   ").commit(current: "Call the bank") == .keep)
    }

    @Test func commitComparesWithTheCurrentTitle() {
        // The card opened on "Call a"; an undo put "Call" back meanwhile.
        #expect(draft("Call a").commit(current: "Call") == .rename("Call a"))
    }

    @Test func cancelAfterTypingRevertsWithTheTypedTitle() {
        #expect(draft(" Call mum ").cancel(current: "Call") == .revert(typed: "Call mum"))
    }

    @Test func cancelUntouchedOrEmptiedJustCloses() {
        #expect(draft("Call").cancel(current: "Call") == .close)
        #expect(draft("").cancel(current: "Call") == .close)
    }
}

/// The capture panel's draft. Today is Thursday 10 December 2026.
@MainActor @Suite struct CaptureDraftTests {
    let cal = calendar()

    func draft(_ text: String = "", defaultDue: CalendarDay? = nil) -> CaptureDraft {
        var d = CaptureDraft(today: cal.at(2026, 12, 10, 9), calendar: cal, defaultDue: defaultDue)
        d.type(text)
        return d
    }

    func hints(_ d: CaptureDraft) -> String {
        d.hints.map { ($0.keys + [$0.label]).joined(separator: " ") }.joined(separator: " | ")
    }

    @Test func hintsByWidthDropAddAnotherThenRemove() {
        let d = draft("Buy milk fri")
        let labels = d.hintsByWidth.map { $0.map(\.label) }
        #expect(labels == [["Remove date", "Save", "Save and add another", "Note", "Discard"],
                           ["Remove date", "Save", "Note", "Discard"], ["Save", "Note", "Discard"]])
    }

    @Test func hintsEmptyTextAndDate() {
        #expect(hints(draft()) == "↓ Note | Esc Close")
        #expect(hints(draft("  ")) == "↓ Note | Esc Close")
        #expect(hints(draft("Buy milk")) == "↩ Save | ⇧↩ Save and add another | ↓ Note | Esc Discard")
        #expect(hints(draft("Buy milk fri")) == "⌘← ⌫ Remove date | ↩ Save | ⇧↩ Save and add another | ↓ Note | Esc Discard")
    }

    @Test func chipFollowsTyping() {
        var d = draft("Call fri")
        #expect(d.chipText == "Fri 11 Dec")
        d.type("day")
        #expect(d.chipText == "Fri 11 Dec")
        d = draft("ENG-123 Fix login redirect fri")
        d.type(" 3pm")
        #expect(d.chipText == "Fri 11 Dec")
        #expect(d.text == "ENG-123 Fix login redirect fri 3pm")
        d = draft("Wrap presents dec 2")
        #expect(d.chipText == "Thu, 2 Dec 2027")
        d.type("4")
        #expect(d.chipText == "Thu 24 Dec")
        #expect(draft("Pay invoice next fri").chipText == "Fri 18 Dec")
    }

    @Test func saveStripsPhraseAndSetsDue() {
        var d = draft("ENG-123 Fix login redirect fri 3pm")
        #expect(d.save(keepOpen: false) == .save(title: "ENG-123 Fix login redirect", due: CalendarDay(year: 2026, month: 12, day: 11), url: nil, note: "", close: true))
        #expect(d.text == "")
        #expect(d.match == nil)
    }

    @Test func saveCollapsesWhitespace() {
        var d = draft("  Buy   milk ")
        #expect(d.save(keepOpen: false) == .save(title: "Buy milk", due: nil, url: nil, note: "", close: true))
    }

    @Test func tomorrowAloneStaysAsTitle() {
        var d = draft("tomorrow")
        #expect(d.chipText == "Fri 11 Dec")
        #expect(d.save(keepOpen: false) == .save(title: "tomorrow", due: CalendarDay(year: 2026, month: 12, day: 11), url: nil, note: "", close: true))
    }

    @Test func blankReturnCloses() {
        var d = draft("  ")
        #expect(d.save(keepOpen: false) == .close)
        #expect(d.text == "")
    }

    @Test func blankKeepOpenBeeps() {
        var d = draft("  ")
        #expect(d.save(keepOpen: true) == .beep)
        #expect(d.text == "  ")
    }

    @Test func keepOpenSaveClearsTextAndRemovedRanges() {
        var d = draft("Friday notes")
        d.removeDate()
        #expect(d.save(keepOpen: true) == .save(title: "Friday notes", due: nil, url: nil, note: "", close: false))
        #expect(d.text == "")
        d.type("Friday")
        #expect(d.chipText == "Fri 11 Dec")
    }

    @Test func removeDateKeepsWordsAndTypingOnDoesNotBringItBack() {
        var d = draft("Friday standup notes")
        #expect(d.chipText == "Fri 11 Dec")
        d.removeDate()
        #expect(d.match == nil)
        #expect(d.text == "Friday standup notes")
        #expect(hints(d) == "↩ Save | ⇧↩ Save and add another | ↓ Note | Esc Discard")
        d.type(" v2")
        #expect(d.match == nil)
        d.setText("Friday standup notes v")
        #expect(d.save(keepOpen: false) == .save(title: "Friday standup notes v", due: nil, url: nil, note: "", close: true))
    }

    @Test func removedRangeMovesWhenTextIsTypedBeforeIt() {
        var d = draft("Call fri")
        d.removeDate()
        d.setText("Do Call fri")
        #expect(d.match == nil)
        d.type(" fri")
        #expect(d.match?.range == NSRange(location: 12, length: 3))
    }

    @Test func removedFriStaysRemovedAfterTyping3pm() {
        var d = draft("Call fri")
        d.removeDate()
        d.type(" 3pm")
        #expect(d.match == nil)
    }

    @Test func removedFridayDoesNotBlockLaterNextFriday() {
        var d = draft("Read the Friday report")
        d.removeDate()
        d.type(" by next friday")
        #expect(d.chipText == "Fri 18 Dec")
        #expect(d.save(keepOpen: false) == .save(title: "Read the Friday report", due: CalendarDay(year: 2026, month: 12, day: 18), url: nil, note: "", close: true))
    }

    @Test(arguments: ["24/7 support rota", "Call mum at 3pm", "yesterday's standup notes"])
    func notDatesInTitle(text: String) {
        var d = draft(text)
        #expect(d.match == nil)
        #expect(d.save(keepOpen: true) == .save(title: text, due: nil, url: nil, note: "", close: false))
    }

    @Test func clearResetsRemovedRanges() {
        var d = draft("Read the Friday report")
        d.removeDate()
        d.type(" tomorrow")
        #expect(d.chipText == "Fri 11 Dec")
        d.clear()
        d.type("Friday")
        #expect(d.chipText == "Fri 11 Dec")
    }

    @Test func newDayMovesFriToNextWeek() {
        var d = draft()
        d.today = cal.at(2026, 12, 11, 9)
        d.type("Weekly review fri")
        #expect(d.chipText == "Fri 18 Dec")
        #expect(d.save(keepOpen: false) == .save(title: "Weekly review", due: CalendarDay(year: 2026, month: 12, day: 18), url: nil, note: "", close: true))
    }

    @Test func pastedPhraseIsNotRead() {
        var d = draft("Call ")
        d.paste(before: "Call ", after: "Call Friday team")
        #expect(d.match == nil)
        d.type(" fri")
        #expect(d.match?.phrase == "fri")
        #expect(d.save(keepOpen: false) == .save(title: "Call Friday team", due: CalendarDay(year: 2026, month: 12, day: 11), url: nil, note: "", close: true))
    }

    @Test func announcesOnlyWhenDayChanges() {
        var d = draft("Call fr")
        #expect(d.announcement == nil)
        d.type("i")
        #expect(d.announcement == "Deadline set to Friday 11 December")
        d.setText("Call friday")
        #expect(d.announcement == nil)
        d.setText("Call next friday")
        #expect(d.announcement == "Deadline set to Friday 18 December")
        d.removeDate()
        #expect(d.announcement == nil)
        d.type(" fri")
        d.setText(d.text)
        #expect(d.announcement == nil)
    }

    @Test func spokenDateNamesTheDay() {
        #expect(draft("Call fri").spokenDate == "Friday 11 December")
        #expect(draft("Call").spokenDate == nil)
    }

    // The main window's ⌘N row (wired next round) uses the same draft.

    @Test func defaultDueAppliesWhenNoDateIsTyped() {
        let today = CalendarDay(year: 2026, month: 12, day: 10)
        var d = draft("Send invoice", defaultDue: today)
        #expect(d.save(keepOpen: false) == .save(title: "Send invoice", due: today, url: nil, note: "", close: true))
        d.type("Send invoice fri")
        #expect(d.save(keepOpen: false) == .save(title: "Send invoice", due: CalendarDay(year: 2026, month: 12, day: 11), url: nil, note: "", close: true))
    }

    @Test func discardReturnsWhatWasTyped() {
        var d = draft("  Buy milk ")
        #expect(d.discard() == "Buy milk")
        #expect(d.text == "")
        #expect(d.discard() == nil)
    }
}

extension CaptureDraft {
    /// Types one character at a time, as the field reports each key press.
    mutating func type(_ s: String) {
        for c in s { setText(text + String(c)) }
    }
}
