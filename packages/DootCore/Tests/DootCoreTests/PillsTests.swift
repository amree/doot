import Foundation
import Testing
@testable import DootCore

// Linear-style pills on new tasks (user request 2026-12-14): status, date and
// link always shown under a new task's title, in the capture panel and the ⌘N card.

@MainActor @Suite struct DraftPillsTests {
    let cal = calendar()
    var now: Date { cal.at(2026, 12, 10, 9) }
    func draft(defaultDue: CalendarDay? = nil) -> CaptureDraft { CaptureDraft(today: now, calendar: cal, defaultDue: defaultDue) }
    var today: CalendarDay { CalendarDay(year: 2026, month: 12, day: 10) }
    var friday: CalendarDay { CalendarDay(year: 2026, month: 12, day: 11) }

    @Test func statusDefaultsToTodoAndIsSaved() {
        var d = draft()
        #expect(d.status == .todo)
        d.setText("Write report")
        d.setStatus(.inProgress)
        guard case .save(_, _, _, _, _, let status, _) = d.save(keepOpen: true) else { Issue.record(); return }
        #expect(status == .inProgress)
        // Back to Todo for the next one.
        #expect(d.status == .todo)
    }

    @Test func datePillShowsTypedSetOrTheViewsDay() {
        var d = draft(defaultDue: today)
        #expect(d.pillDue == today)
        d.setText("call bank fri")
        #expect(d.pillDue == friday)
        // x on a typed date: back to the view's day; x again: empty.
        d.removeDate()
        #expect(d.pillDue == today)
        #expect(d.text == "call bank fri")
        d.removeDate()
        #expect(d.pillDue == nil)
        #expect(d.pillDateText == nil)
        d.setText("Write report")
        guard case .save(_, let due, _, _, _, _, _) = d.save(keepOpen: false) else { Issue.record(); return }
        #expect(due == nil)
    }

    @Test func thePopoverSetsOrClearsTheDate() {
        var d = draft()
        d.setText("call bank fri")
        d.setDate(today)
        // The typed phrase is no longer read; its words stay.
        #expect(d.pillDue == today)
        #expect(d.text == "call bank fri")
        d.setDate(nil)
        #expect(d.pillDue == nil)
        // Typing a date again fills it.
        d.setText("call bank fri, then tue")
        #expect(d.pillDue != nil)
    }

    @Test func linkPillFollowsThePasteRule() {
        var d = draft()
        d.fetchEnabled = true
        let r = d.setLink(URL(string: "https://github.com/acme/api/issues/42"))
        // An empty title takes the host title, and the page's title is asked for.
        #expect(d.text == "acme/api#42")
        #expect(r != nil)
        var typed = draft()
        typed.fetchEnabled = true
        typed.setText("Fix the crash")
        #expect(typed.setLink(URL(string: "https://github.com/acme/api/issues/42")) == nil)
        #expect(typed.text == "Fix the crash")
        #expect(typed.link?.url.absoluteString == "https://github.com/acme/api/issues/42")
        _ = typed.setLink(nil)
        #expect(typed.link == nil)
    }
}

@MainActor @Suite struct NewTaskPillsTests {
    @Test func statusPillOnANewCardSavesStarted() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Write report")
        h.statusPopover()
        #expect(StatusPopoverState(current: h.state.statusTargets(h.tasks)).picked == .todo)
        h.run { [clock = h.clock] in $0.pickStatus(.inProgress, now: clock, $1) }
        #expect(h.state.editor?.draft?.status == .inProgress)
        #expect(h.statusOf("") == .todo)
        h.returnKey()
        #expect(h.statusOf("Write report") == .inProgress)
        // Started, it lives in Today; it stays here until the view changes.
        h.show(.today)
        #expect(h.rows.contains("Write report"))
    }

    @Test func datePillFollowsCommandTAndTheDatePopover() {
        // In Upcoming, so the new day keeps the card in the view (a date
        // that moves the row closes the card, as before the pills).
        var h = Harness()
        h.show(.upcoming)
        h.newTask()
        h.type("Pay rent")
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 11))
        h.popover()
        h.pick(h.day(2026, 12, 14))
        #expect(h.state.editor?.draft?.pillDue == h.day(2026, 12, 14))
        h.returnKey()
        #expect(h.due("Pay rent") == "2026-12-14")
    }

    @Test func aDatePickedOnANewInboxCardKeepsTheCardOpen() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Pay rent")
        h.popover()
        h.pick(h.day(2026, 12, 10))
        #expect(h.state.editor?.isNew == true)
        #expect(h.undoName == "Undo Set Date")
        h.returnKey()
        #expect(h.due("Pay rent") == "2026-12-10")
        #expect(h.state.isKeptInPlace(h.id("Pay rent")))
    }

    @Test func linkPillOnANewCard() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("Fix the crash")
        h.linkPopover()
        _ = h.state.setDraftLink(URL(string: "https://github.com/acme/api/issues/42"))
        #expect(h.state.linkPopoverID == nil)
        h.returnKey()
        #expect(h.record("Fix the crash")?.url?.absoluteString == "https://github.com/acme/api/issues/42")
    }

    @Test func captureSavesItsStatus() {
        guard case .insert(let r) = ListState.capture("A", due: nil, status: .inProgress, now: .now) else { Issue.record(); return }
        #expect(r.status == .inProgress)
    }

    @Test func controlLIsEditLink() {
        #expect(ListKeys.isLinkAlias(command: false, shift: false, option: false, control: true, characters: "l", keyCode: 37))
        #expect(ListKeys.isLinkAlias(command: false, shift: false, option: false, control: true, characters: "д", keyCode: 37))
        #expect(!ListKeys.isLinkAlias(command: true, shift: false, option: false, control: true, characters: "l", keyCode: 37))
        #expect(!ListKeys.isLinkAlias(command: false, shift: false, option: false, control: false, characters: "l", keyCode: 37))
    }
}
