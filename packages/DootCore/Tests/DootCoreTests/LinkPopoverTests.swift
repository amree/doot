import Foundation
import Testing
@testable import DootCore

// The link popover (1.1, DECISIONS 2026-12-14: the property standard, the
// link as its first property).

@Suite struct LinkPopoverStateTests {
    let page = URL(string: "https://example.com/post")!

    func html(_ title: String) -> LinkFetch { LinkFetch(html: "<html><head><title>\(title)</title></head>", finalURL: nil, status: 200) }

    @Test func typedLinksFollowThePasteRules() {
        #expect(LinkRules.typed("  https://example.com/a ") == URL(string: "https://example.com/a"))
        #expect(LinkRules.typed("message://%3Cabc@mail.example.com%3E") != nil)
        #expect(LinkRules.typed("slack://channel?id=C1") != nil)
        // No guessing: a bare host, other schemes, two words.
        #expect(LinkRules.typed("example.com") == nil)
        #expect(LinkRules.typed("ftp://example.com") == nil)
        #expect(LinkRules.typed("file:///etc/hosts") == nil)
        #expect(LinkRules.typed("https://example.com and more") == nil)
        #expect(LinkRules.typed("slack:general") == nil)
    }

    @Test func returnSavesClearsOrComplains() {
        var s = LinkPopoverState(current: page, title: "Post")
        #expect(s.text == "https://example.com/post")
        #expect(s.submit() == .close)
        s.setText("https://example.com/other")
        #expect(s.submit() == .save(URL(string: "https://example.com/other"), title: nil))
        s.setText("   ")
        #expect(s.submit() == .save(nil, title: nil))
        s.setText("example.com")
        #expect(s.submit() == .invalid)
        #expect(s.message == LinkPopoverState.invalidMessage)
        s.setText("https://example.com")
        #expect(s.message == nil)
        #expect(s.remove() == .save(nil, title: nil))
        var none = LinkPopoverState(current: nil, title: "Post")
        #expect(none.text.isEmpty)
        #expect(none.submit() == .close)
        #expect(none.remove() == .close)
    }

    @Test func offersThePageTitleOnlyWhenFetchingAndAccepted() {
        var s = LinkPopoverState(current: nil, title: "Read later")
        s.setText("https://example.com/post")
        #expect(s.fetchRequest(enabled: false) == nil)
        let f = s.fetchRequest(enabled: true)!
        #expect(f.url == page)
        // Asked once per link.
        #expect(s.fetchRequest(enabled: true) == nil)
        s.fetched(f, html("A good post"))
        #expect(s.offer == "A good post")
        #expect(s.useTitle() == .save(page, title: "A good post"))
        // Editing the field away drops the offer.
        s.setText("https://example.com/other")
        #expect(s.offer == nil)
        #expect(s.useTitle() == .close)
    }

    @Test func noOfferForLoginsErrorsLocalHostsOrTheSameTitle() {
        var s = LinkPopoverState(current: nil, title: "A good post")
        s.setText("https://example.com/post")
        var f = s.fetchRequest(enabled: true)!
        s.fetched(f, html("A good post"))
        #expect(s.offer == nil)
        s = LinkPopoverState(current: nil, title: "x")
        s.setText("https://example.com/post")
        f = s.fetchRequest(enabled: true)!
        s.fetched(f, html("Sign in · Slack"))
        #expect(s.offer == nil)
        s = LinkPopoverState(current: nil, title: "x")
        s.setText("https://example.com/post")
        f = s.fetchRequest(enabled: true)!
        s.fetched(f, LinkFetch(html: "<title>Gone</title>", finalURL: nil, status: 404))
        #expect(s.offer == nil)
        s.setText("https://nas.local/a")
        #expect(s.fetchRequest(enabled: true) == nil)
    }

    /// Review fix 3 (privacy): a fetch only after a paste or Get Page Title,
    /// never on opening or while typing.
    /// Review fixes (privacy): only the paste action asks for a fetch, not
    /// opening, typing, undo, dictation or an input method (all `setText`).
    @Test func onlyAPasteAsksForAFetch() {
        var s = LinkPopoverState(current: page, title: "x")
        #expect(s.fetching == nil)
        // A sibling link pasted over the selected one fetches.
        let sibling = s.paste("https://example.com/other")
        #expect(sibling)
        var empty = LinkPopoverState(current: nil, title: "x")
        let words = empty.paste("not a link at all")
        #expect(!words)
        empty.setText("https://example.com/post")
        #expect(empty.fetching == nil)
    }

    @Test func aFailedFetchCanBeTriedAgain() {
        var s = LinkPopoverState(current: nil, title: "x")
        s.setText("https://example.com/post")
        let f = s.fetchRequest(enabled: true)!
        s.fetched(f, nil)
        #expect(s.offer == nil)
        #expect(s.canFetch(enabled: true))
        let again = s.fetchRequest(enabled: true)!
        s.fetched(again, html("Post"))
        #expect(s.offer == "Post")
        // Done once: not asked again for the same link.
        #expect(!s.canFetch(enabled: true))
        #expect(s.fetchRequest(enabled: true) == nil)
    }

    @Test func aResultForALinkNoLongerInTheFieldIsDropped() {
        var s = LinkPopoverState(current: nil, title: "x")
        s.setText("https://example.com/post")
        let f = s.fetchRequest(enabled: true)!
        s.setText("https://example.com/other")
        s.fetched(f, html("Post"))
        #expect(s.offer == nil)
        // The field's link can still be fetched.
        #expect(s.canFetch(enabled: true))
        s.setText("https://example.com/post")
        #expect(s.canFetch(enabled: true))
    }

    @Test func loginRedirectsAndUnknownStatus() {
        let login = LinkFetch(html: "<title>Welcome back</title>", finalURL: URL(string: "https://example.com/login"), status: 200)
        #expect(LinkRules.pageTitle(page, login) == nil)
        let noStatus = LinkFetch(html: "<title>A good post</title>", finalURL: nil, status: nil)
        #expect(LinkRules.pageTitle(page, noStatus) == "A good post")
        #expect(LinkRules.pageTitle(page, nil) == nil)
    }

    @Test func aStaleFetchIsIgnored() {
        var s = LinkPopoverState(current: nil, title: "x")
        s.setText("https://example.com/post")
        let old = s.fetchRequest(enabled: true)!
        s.setText("https://example.com/other")
        let new = s.fetchRequest(enabled: true)!
        s.fetched(old, html("Old"))
        #expect(s.offer == nil)
        s.fetched(new, html("New"))
        #expect(s.offer == "New")
    }
}

@MainActor @Suite struct LinkPopoverListStateTests {
    let other = URL(string: "https://example.com/other")!

    @Test func opensOnExactlyOneSavedTask() {
        var h = Harness()
        h.select("Send November invoice")
        h.linkPopover()
        #expect(h.state.linkPopoverID == h.id("Send November invoice"))
        #expect(h.state.menuState(h.tasks).popover)
        h.state.linkPopoverID = nil
        h.select("Send November invoice", "Review launch checklist")
        #expect(!h.state.menuState(h.tasks).linkEnabled)
        h.linkPopover()
        #expect(h.state.linkPopoverID == nil)
        // A row's host label or chip names its task.
        h.linkPopover("Review launch checklist")
        #expect(h.selected == ["Review launch checklist"])
        #expect(h.state.linkPopoverID == h.id("Review launch checklist"))
    }

    /// Since the pills (2026-12-14) a ⌘N card's link pill has the popover too.
    @Test func onANewTaskButNotADeletedOne() {
        var h = Harness()
        h.newTask()
        #expect(h.state.menuState(h.tasks).linkEnabled)
        h.linkPopover()
        #expect(h.state.linkPopoverID == h.state.editingID)
        h.esc()
        #expect(!h.state.popoverOpen)
        h.select("Send November invoice")
        h.delete()
        h.show(.deleted)
        h.select("Send November invoice")
        #expect(!h.state.menuState(h.tasks).linkEnabled)
        h.linkPopover()
        #expect(h.state.linkPopoverID == nil)
    }

    @Test func onTheOpenCardAndInSearch() {
        var h = Harness()
        h.open("Send November invoice")
        #expect(h.state.menuState(h.tasks).linkEnabled)
        h.linkPopover()
        #expect(h.state.linkPopoverID == h.id("Send November invoice"))
        h.state.linkPopoverID = nil
        h.esc()
        h.run { $0.setQuery("invoice", $1) }
        #expect(h.state.menuState(h.tasks).linkEnabled)
        #expect(!MenuState(selected: 1, confirming: true).linkEnabled)
        #expect(!MenuState(selected: 1, popover: true).linkEnabled)
    }

    @Test func addChangeRemoveEachOneUndoStep() {
        var h = Harness()
        h.select("Send November invoice")
        h.linkPopover()
        h.run { [other] in $0.setLink(other, $1) }
        #expect(h.state.linkPopoverID == nil)
        #expect(h.record("Send November invoice")?.url == other)
        #expect(h.undoName == "Undo Add Link")
        h.linkPopover()
        h.run { $0.setLink(URL(string: "https://example.com/third")!, $1) }
        #expect(h.undoName == "Undo Change Link")
        h.linkPopover()
        h.run { $0.setLink(nil, $1) }
        #expect(h.undoName == "Undo Remove Link")
        #expect(h.record("Send November invoice")?.url == nil)
        h.undo()
        #expect(h.record("Send November invoice")?.url == URL(string: "https://example.com/third"))
        h.undo()
        h.undo()
        #expect(h.record("Send November invoice")?.url == nil)
        h.redo()
        #expect(h.record("Send November invoice")?.url == other)
        #expect(h.undos.count == 1)
    }

    @Test func useTitleRenamesInTheSameStep() {
        var h = Harness()
        h.select("Send November invoice")
        h.linkPopover()
        h.run { [other] in $0.setLink(other, title: "Invoice page", $1) }
        #expect(h.record("Invoice page")?.url == other)
        #expect(h.undos.count == 1)
        h.undo()
        #expect(h.record("Send November invoice")?.url == nil)
        // The same link, a title only.
        h.redo()
        h.linkPopover()
        h.run { [other] in $0.setLink(other, title: "Better", $1) }
        #expect(h.undoName == "Undo Use Page Title")
    }

    @Test func useTitleWithTheCardOpen() {
        var h = Harness()
        h.open("Send November invoice")
        h.linkPopover()
        h.run { [other] in $0.setLink(other, title: "Invoice page", $1) }
        // The untouched title field follows, so closing keeps the new title.
        #expect(h.editing == "Invoice page")
        h.returnKey()
        #expect(h.record("Invoice page") != nil)
        // A typed title wins.
        h.open("Invoice page")
        h.setDraft("Typed")
        h.linkPopover()
        h.run { $0.setLink(URL(string: "https://example.com/b")!, title: "Page", $1) }
        h.returnKey()
        #expect(h.record("Typed") != nil)
    }

    @Test func noStepWhenNothingChangesOrNoPopover() {
        var h = Harness()
        h.select("Send November invoice")
        h.run { [other] in $0.setLink(other, $1) }
        #expect(h.undos.isEmpty)
        h.linkPopover()
        h.run { $0.setLink(nil, $1) }
        #expect(h.undos.isEmpty)
    }

    @Test func anotherRowsLinkClosesTheCardFirst() {
        var h = Harness()
        h.open("Send November invoice")
        h.setDraft("Send invoice now")
        h.linkPopover("Review launch checklist")
        #expect(h.state.editingID == nil)
        #expect(h.record("Send invoice now") != nil)
        #expect(h.state.linkPopoverID == h.id("Review launch checklist"))
        #expect(h.selected == ["Review launch checklist"])
    }

    /// Review fix 2: undo of "Use title" with the card open puts the field back too.
    @Test func undoOfUseTitleWithTheCardOpen() {
        var h = Harness()
        let other = URL(string: "https://example.com/other")!
        h.open("Send November invoice")
        h.linkPopover()
        h.run { $0.setLink(other, title: "Invoice page", $1) }
        h.undo()
        #expect(h.editing == "Send November invoice")
        h.returnKey()
        #expect(h.record("Send November invoice")?.url == nil)
        #expect(h.record("Invoice page") == nil)
    }

    @Test func aTypedTitleSurvivesUndoOfALinkStep() {
        var h = Harness()
        h.open("Send November invoice")
        h.linkPopover()
        h.run { $0.setLink(URL(string: "https://example.com/other")!, title: "Invoice page", $1) }
        h.setDraft("Typed")
        h.undo()
        #expect(h.editing == "Typed")
        h.returnKey()
        #expect(h.record("Typed")?.url == nil)
    }

    @Test func searchAndNewTaskCloseIt() {
        var h = Harness()
        h.select("Send November invoice")
        h.linkPopover()
        h.run { $0.beginSearch($1) }
        #expect(h.state.linkPopoverID == nil)
        h.run { $0.endSearch($1) }
        h.linkPopover()
        h.run { $0.setQuery("invoice", $1) }
        #expect(h.state.linkPopoverID == nil)
        h.run { $0.endSearch($1) }
        h.select("Send November invoice")
        h.linkPopover()
        h.newTask()
        #expect(h.state.linkPopoverID == nil)
    }

    @Test func closeTaskIsOffUnderAPopover() {
        #expect(MenuState(editing: true).closeEnabled)
        #expect(!MenuState(editing: true, popover: true).closeEnabled)
    }

    @Test func otherPopoverCloses() {
        var h = Harness()
        h.select("Send November invoice")
        h.popover()
        h.linkPopover()
        #expect(h.state.datePopoverID == nil)
        h.popover()
        #expect(h.state.linkPopoverID == nil)
        h.linkPopover()
        h.show(.inbox)
        #expect(h.state.linkPopoverID == nil)
    }
}
