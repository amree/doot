import Foundation
import Testing
@testable import DootCore

/// M5 in the shared draft: the link chip, its title, the fetch, and the
/// Linear touches (⇧Return keeps the date, "Added: …", mixed paste).
/// Today is Thursday 10 December 2026.
@MainActor @Suite struct LinkDraftTests {
    let cal = calendar()
    let linear = "https://linear.app/acme/issue/ENG-482/fix-webhook-retry"

    func draft(_ text: String = "", fetch: Bool = true) -> CaptureDraft {
        var d = CaptureDraft(today: cal.at(2026, 12, 10, 9), calendar: cal)
        d.fetchEnabled = fetch
        d.type(text)
        return d
    }

    func page(_ title: String, status: Int = 200, final: String? = nil) -> LinkFetch {
        LinkFetch(html: "<html><head><title>\(title)</title></head>", finalURL: final.flatMap(URL.init(string:)), status: status)
    }

    func hints(_ d: CaptureDraft) -> String {
        d.hints.map { ($0.keys + [$0.label]).joined(separator: " ") }.joined(separator: " | ")
    }

    // MARK: Paste

    @Test func pastedLinkBecomesChipWithHostTitleAndAsksForAFetch() {
        var d = draft()
        let request = d.paste(before: "", after: linear)
        #expect(d.link?.url.absoluteString == linear)
        #expect(d.text == "ENG-482 Fix webhook retry")
        #expect(request?.url.absoluteString == linear)
        #expect(request?.provisional == "ENG-482 Fix webhook retry")
        #expect(d.linkStatus == "Fetching title…")
        #expect(d.link?.label == "linear.app/…/ENG-482")
    }

    @Test func clipboardTitleWinsAndNothingIsFetched() {
        var d = draft()
        let request = d.paste(before: "", after: linear, clipboardTitle: "Fix the webhook retry · Linear issue")
        #expect(d.text == "Fix the webhook retry · Linear issue")
        #expect(request == nil)
        #expect(d.linkStatus == nil)
    }

    @Test func clipboardTitleThatIsTheLinkAgainIsIgnored() {
        var d = draft()
        #expect(d.paste(before: "", after: linear, clipboardTitle: linear) != nil)
        #expect(d.text == "ENG-482 Fix webhook retry")
    }

    @Test func settingOffMeansNoFetch() {
        var d = draft(fetch: false)
        #expect(d.paste(before: "", after: linear) == nil)
        #expect(d.text == "ENG-482 Fix webhook retry")
        #expect(d.linkStatus == nil)
    }

    @Test(arguments: ["message://%3C0A1B2C@mail.example.com%3E", "slack://channel?team=T1&id=C1"])
    func mailAndSlackLinksAreNeverFetched(link: String) {
        var d = draft()
        #expect(d.paste(before: "", after: link) == nil)
        #expect(d.link != nil)
    }

    @Test func mixedPastePutsTheLinkInTheChipAndTheRestInTheTitle() {
        var d = draft()
        let request = d.paste(before: "", after: "fix this \(linear) please")
        #expect(d.link?.url.absoluteString == linear)
        #expect(d.text == "fix this please")
        #expect(request == nil)
        #expect(d.save(keepOpen: false) == .save(title: "fix this please", due: nil, url: URL(string: linear), note: "", close: true))
    }

    @Test func linkPastedAfterTypedTextKeepsTheTypedTitle() {
        var d = draft("Review ")
        #expect(d.paste(before: "Review ", after: "Review " + linear) == nil)
        #expect(d.text == "Review ")
        #expect(d.save(keepOpen: false) == .save(title: "Review", due: nil, url: URL(string: linear), note: "", close: true))
    }

    @Test func pastedTitleIsNotReadForDates() {
        var d = draft()
        d.paste(before: "", after: "https://example.com/notes", clipboardTitle: "Notes for Friday")
        #expect(d.match == nil)
        d.type(" fri")
        #expect(d.chipText == "Fri 11 Dec")
        #expect(d.save(keepOpen: false) == .save(title: "Notes for Friday", due: CalendarDay(year: 2026, month: 12, day: 11),
                                                 url: URL(string: "https://example.com/notes"), note: "", close: true))
    }

    @Test func pasteWithoutALinkIsPlainTextNotReadForDates() {
        var d = draft()
        #expect(d.paste(before: "", after: "Plan for Friday") == nil)
        #expect(d.link == nil)
        #expect(d.match == nil)
    }

    // MARK: Typed links

    @Test func typedLinkBecomesTheChipAtTheSpace() {
        var d = draft("https://github.com/acme/api/issues/42")
        #expect(d.link == nil)
        let request = d.setText(d.text + " ")
        #expect(d.link?.url.absoluteString == "https://github.com/acme/api/issues/42")
        #expect(d.text == "acme/api#42")
        #expect(request != nil)
    }

    @Test func typedLinkAfterWordsLeavesTheWords() {
        var d = draft("check https://example.com/a")
        #expect(d.setText(d.text + " ") == nil)
        #expect(d.text == "check ")
        #expect(d.link?.url.absoluteString == "https://example.com/a")
    }

    @Test func typedLinkWithNoSpaceIsFoundOnSave() {
        var d = draft("see https://example.com/docs/setup")
        #expect(d.save(keepOpen: false) == .save(title: "see", due: nil, url: URL(string: "https://example.com/docs/setup"), note: "", close: true))
        var e = draft("https://example.com/docs/setup")
        #expect(e.save(keepOpen: false) == .save(title: "example.com · docs/setup", due: nil,
                                                 url: URL(string: "https://example.com/docs/setup"), note: "", close: true))
    }

    // MARK: The fetch and "user edited"

    @Test func fetchedTitleReplacesTheUntouchedTitle() {
        var d = draft()
        let request = d.paste(before: "", after: linear)!
        let taken = d.fetched(request, page("Fix webhook retry with backoff"))
        #expect(taken)
        #expect(d.text == "Fix webhook retry with backoff")
        #expect(d.linkStatus == nil)
        #expect(d.save(keepOpen: false) == .save(title: "Fix webhook retry with backoff", due: nil, url: URL(string: linear), note: "", close: true))
    }

    @Test func fetchedTitleKeepsWordsTypedAfterIt() {
        var d = draft()
        let request = d.paste(before: "", after: linear)!
        d.type(" fri")
        let taken = d.fetched(request, page("Webhook retry"))
        #expect(taken)
        #expect(d.text == "Webhook retry fri")
        #expect(d.chipText == "Fri 11 Dec")
    }

    @Test func editedTitleIsNotReplaced() {
        var d = draft()
        let request = d.paste(before: "", after: linear)!
        d.setText("ENG-482 my words")
        let taken = d.fetched(request, page("Webhook retry"))
        #expect(taken)
        #expect(d.text == "ENG-482 my words")
        #expect(d.linkStatus == nil)
    }

    @Test func loginPageOrErrorKeepsTheHostTitle() {
        var d = draft()
        let request = d.paste(before: "", after: linear)!
        d.fetched(request, page("Log in to Linear"))
        #expect(d.text == "ENG-482 Fix webhook retry")
        var e = draft()
        let r2 = e.paste(before: "", after: linear)!
        e.fetched(r2, page("Webhook retry", status: 404))
        #expect(e.text == "ENG-482 Fix webhook retry")
        var f = draft()
        let r3 = f.paste(before: "", after: linear)!
        f.fetched(r3, page("Acme", final: "https://linear.app/login"))
        #expect(f.text == "ENG-482 Fix webhook retry")
    }

    @Test func failedFetchStopsTheSpinner() {
        var d = draft()
        let request = d.paste(before: "", after: linear)!
        let taken = d.fetched(request, nil)
        #expect(taken)
        #expect(d.linkStatus == nil)
        #expect(d.text == "ENG-482 Fix webhook retry")
    }

    @Test func staleResultIsNotTheDraftsAfterRemovalOrSave() {
        var d = draft()
        let request = d.paste(before: "", after: linear)!
        d.removeLink()
        let taken = d.fetched(request, page("X"))
        #expect(!taken)
        #expect(d.text == "ENG-482 Fix webhook retry")
        var e = draft()
        let r2 = e.paste(before: "", after: linear)!
        _ = e.save(keepOpen: true)
        let takenByNext = e.fetched(r2, page("X"))
        #expect(!takenByNext)
        #expect(e.text == "")
    }

    @Test func lateTitleIsTheFetchedOneOrNil() {
        var d = draft()
        let request = d.paste(before: "", after: linear)!
        #expect(CaptureDraft.lateTitle(request, page("Webhook retry")) == "Webhook retry")
        #expect(CaptureDraft.lateTitle(request, page("Sign in")) == nil)
        #expect(CaptureDraft.lateTitle(request, nil) == nil)
    }

    // MARK: Chips and hints

    @Test func backspaceRemovesTheLinkThenTheDate() {
        var d = draft("call fri")
        d.paste(before: d.text, after: d.text + " " + linear)
        #expect(hints(d) == "⌘← ⌫ Remove link | ↩ Save | ⇧↩ Save and add another | ↓ Note | Esc Discard")
        d.removeLastChip()
        #expect(d.link == nil)
        #expect(d.chipText == "Fri 11 Dec")
        #expect(hints(d) == "⌘← ⌫ Remove date | ↩ Save | ⇧↩ Save and add another | ↓ Note | Esc Discard")
        d.removeLastChip()
        #expect(d.chipText == nil)
        #expect(d.text == "call fri")
    }

    @Test func linkWithNoTextSavesItsHostTitleAndShowsSave() {
        var d = draft()
        d.paste(before: "", after: linear)
        d.setText("")
        #expect(hints(d) == "⌫ Remove link | ↩ Save | ⇧↩ Save and add another | ↓ Note | Esc Discard")
        #expect(d.save(keepOpen: false) == .save(title: "ENG-482 Fix webhook retry", due: nil, url: URL(string: linear), note: "", close: true))
    }

    @Test func clipboardHintOnlyOnAnEmptyField() {
        var d = draft()
        d.clipboardHasLink = true
        #expect(d.clipboardHint == "Link on clipboard: press ⌘V")
        d.type("x")
        #expect(d.clipboardHint == nil)
        d.setText("")
        d.paste(before: "", after: linear)
        #expect(d.clipboardHint == nil)
    }

    // MARK: ⇧Return (Linear touches 2 and 3)

    @Test func addAnotherKeepsTheDateChipAndSaysWhatWasAdded() {
        var d = draft("Call bank fri")
        d.paste(before: d.text, after: d.text + " " + linear)
        let fri = CalendarDay(year: 2026, month: 12, day: 11)
        #expect(d.save(keepOpen: true) == .save(title: "Call bank", due: fri, url: URL(string: linear), note: "", close: false))
        #expect(d.text == "")
        #expect(d.link == nil)
        #expect(d.chipText == "Fri 11 Dec")
        #expect(d.added == "Call bank")
        #expect(d.announcement == "Added: Call bank")
        #expect(hints(d) == "⌫ Remove date | ↓ Note | Esc Close")
        d.type("Pay rent")
        #expect(d.added == nil)
        #expect(d.save(keepOpen: false) == .save(title: "Pay rent", due: fri, url: nil, note: "", close: true))
        #expect(d.chipText == nil)
    }

    @Test func keptDateGivesWayToATypedOneAndGoesWithBackspace() {
        var d = draft("A fri")
        _ = d.save(keepOpen: true)
        d.type("B tomorrow")
        #expect(d.chipText == "Fri 11 Dec")
        d.setText("B next fri")
        #expect(d.chipText == "Fri 18 Dec")
        var e = draft("A fri")
        _ = e.save(keepOpen: true)
        e.removeLastChip()
        #expect(e.chipText == nil)
        e.type("B")
        #expect(e.save(keepOpen: false) == .save(title: "B", due: nil, url: nil, note: "", close: true))
    }

    @Test func addAnotherWithoutADateKeepsNone() {
        var d = draft("A")
        _ = d.save(keepOpen: true)
        #expect(d.chipText == nil)
        d.dismissAdded()
        #expect(d.added == nil)
    }

    @Test func addedIsAnnouncedOnce() {
        var d = draft("A")
        _ = d.save(keepOpen: true)
        #expect(d.announcement == "Added: A")
        d.announced()
        d.clipboardHasLink = true
        d.dismissAdded()
        #expect(d.announcement == nil)
    }

    @Test func escDiscardsTheKeptDateToo() {
        var d = draft("A fri")
        _ = d.save(keepOpen: true)
        #expect(d.discard() == nil)
        #expect(d.chipText == nil)
    }
}

/// Review M5 must-fix 1: only the paste action is a paste. Text that comes
/// in several characters at once any other way is typing, and its dates
/// are read: ⌘Z restoring a deletion, autocorrect, a text replacement,
/// dictation.
@MainActor @Suite struct TypedNotPastedTests {
    let cal = calendar()
    func draft() -> CaptureDraft { CaptureDraft(today: cal.at(2026, 12, 10, 9), calendar: cal) }

    @Test(arguments: [("", "Call bob fri"), ("meet tommorow", "meet tomorrow"), ("tmrw", "tomorrow"),
                      ("call ", "call next friday")])
    func severalCharactersAtOnceAreStillRead(before: String, after: String) {
        var d = draft()
        d.setText(before)
        d.setText(after)
        #expect(d.match != nil, "\(after)")
    }

    @Test func thePasteActionIsNotRead() {
        var d = draft()
        d.paste(before: "", after: "Call bob fri")
        #expect(d.match == nil)
    }

    @Test func aResultForAnotherRequestIsRefused() {
        var d = draft()
        d.fetchEnabled = true
        let mine = d.paste(before: "", after: "https://github.com/acme/web/pull/7")!
        let other = CaptureDraft.FetchRequest(id: UUID(), url: mine.url, provisional: mine.provisional)
        let taken = d.fetched(other, LinkFetch(html: "<title>Nope</title>", finalURL: nil, status: 200))
        #expect(!taken)
        #expect(d.text == mine.provisional)
    }

    @Test func aFetchedTitleIsNotReadForDates() {
        var d = draft()
        d.fetchEnabled = true
        let r = d.paste(before: "", after: "https://github.com/acme/web/pull/7")!
        d.fetched(r, LinkFetch(html: "<title>Ship it on Friday</title>", finalURL: nil, status: 200))
        #expect(d.text == "Ship it on Friday")
        #expect(d.match == nil)
    }
}

/// The ⌘N card's side of M5, through `ListState`.
@MainActor @Suite struct ListStateLinkTests {
    let linear = "https://linear.app/acme/issue/ENG-482/fix-webhook-retry"

    @Test func pasteIntoTheCardIsAPasteNotTyping() {
        // Review features should-fix 2: pasted words are not read as a date.
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.state.pasteIntoDraft(before: "", after: "Plan for Friday")
        #expect(h.state.editor?.draft?.match == nil)
        h.returnKey()
        #expect(h.due("Plan for Friday") == nil)
    }

    @Test func cardPasteMakesALinkedTaskAndAsksForAFetchOnlyWhenOn() {
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        #expect(h.state.pasteIntoDraft(before: "", after: linear) == nil)
        h.esc()
        h.state.fetchLinkTitles = true
        h.newTask()
        #expect(h.state.pasteIntoDraft(before: "", after: "https://github.com/acme/web/pull/7") != nil)
        h.returnKey()
        #expect(h.record("acme/web#7")?.url == URL(string: "https://github.com/acme/web/pull/7"))
    }

    @Test func lateFetchRenamesTheSavedTaskOnlyIfItsTitleIsUnchanged() {
        var h = Harness()
        h.state.fetchLinkTitles = true
        h.show(.inbox)
        h.newTask()
        let request = h.state.pasteIntoDraft(before: "", after: linear)!
        h.returnKey()
        let page = LinkFetch(html: "<title>Webhook retry</title>", finalURL: nil, status: 200)
        h.run { $0.linkFetched(request, page, $1) }
        #expect(h.record("Webhook retry")?.url == URL(string: linear))
        #expect(h.undoName == "Undo New Task")
        // Renamed by hand first: left alone.
        h.newTask()
        let r2 = h.state.pasteIntoDraft(before: "", after: "https://example.com/a/b")!
        h.setDraft("Mine")
        h.returnKey()
        h.run { $0.linkFetched(r2, page, $1) }
        #expect(h.record("Mine") != nil)
    }

    @Test func lateTitleSkipsATaskChangedSinceTheSave() {
        // Review M5 should-fix 2: Space before the fetch ends snapshots the
        // provisional title for undo; renaming now would be lost by ⌘Z.
        var h = Harness()
        h.state.fetchLinkTitles = true
        h.show(.inbox)
        h.newTask()
        let request = h.state.pasteIntoDraft(before: "", after: linear)!
        h.returnKey()
        h.space()
        h.run { $0.linkFetched(request, LinkFetch(html: "<title>Webhook retry</title>", finalURL: nil, status: 200), $1) }
        #expect(h.last.changes.isEmpty)
    }

    @Test func lateTitleRenamesOnlyTheTaskThisDraftSaved() {
        var h = Harness()
        h.state.fetchLinkTitles = true
        h.show(.inbox)
        h.newTask()
        let request = h.state.pasteIntoDraft(before: "", after: linear)!
        h.returnKey()
        let twin = TaskRecord(title: request.provisional, url: URL(string: linear), createdAt: h.clock)
        h.tasks.append(twin)
        h.run { $0.linkFetched(request, LinkFetch(html: "<title>Webhook retry</title>", finalURL: nil, status: 200), $1) }
        #expect(h.last.changes.count == 1)
        #expect(h.tasks.first { $0.id == twin.id }?.title == request.provisional)
        // A second answer to the same request does nothing.
        h.run { $0.linkFetched(request, LinkFetch(html: "<title>Other</title>", finalURL: nil, status: 200), $1) }
        #expect(h.last.changes.isEmpty)
    }

    @Test func lateTitleLeavesATaskOpenAsACard() {
        var h = Harness()
        h.state.fetchLinkTitles = true
        h.show(.inbox)
        h.newTask()
        let request = h.state.pasteIntoDraft(before: "", after: linear)!
        h.returnKey()
        let saved = h.tasks.last { $0.url == URL(string: linear) }!.id
        h.run { $0.openTask(saved, $1) }
        h.run { $0.linkFetched(request, LinkFetch(html: "<title>Webhook retry</title>", finalURL: nil, status: 200), $1) }
        #expect(h.last.changes.isEmpty)
    }

    @Test func fetchForTheOpenCardGoesToItsDraft() {
        var h = Harness()
        h.state.fetchLinkTitles = true
        h.newTask()
        let request = h.state.pasteIntoDraft(before: "", after: linear)!
        h.run { $0.linkFetched(request, LinkFetch(html: "<title>Webhook retry</title>", finalURL: nil, status: 200), $1) }
        #expect(h.editing == "Webhook retry")
        #expect(h.last.changes.isEmpty)
    }

    @Test func undoOfADiscardMidFetchHasNoSpinner() {
        var h = Harness()
        h.state.fetchLinkTitles = true
        h.newTask()
        h.state.pasteIntoDraft(before: "", after: linear)
        h.esc()
        h.undo()
        #expect(h.state.editor?.draft?.link != nil)
        #expect(h.state.editor?.draft?.linkStatus == nil)
    }

    @Test func addAnotherInTheCardTakesTheDraftsOwnDecision() {
        // Review features should-fix 1: one ⇧Return path for the panel and the card.
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("call bank fri")
        h.run { [clock = h.clock] in $0.addAnother(now: clock, $1) }
        #expect(h.due("call bank") == "2026-12-11")
        #expect(h.state.view == .inbox)
        #expect(h.state.editor?.isNew == true)
        #expect(h.state.editor?.draft?.chipText == "Fri 11 Dec")
        #expect(h.state.editor?.draft?.added == "call bank")
        #expect(h.undoName == "Undo New Task")
        h.type("pay rent")
        h.closeQuietly()
        #expect(h.due("pay rent") == "2026-12-11")
    }

    @Test func addAnotherWithNothingTypedDoesNothing() {
        var h = Harness()
        h.newTask()
        let before = h.tasks.count
        h.run { [clock = h.clock] in $0.addAnother(now: clock, $1) }
        #expect(h.tasks.count == before)
        #expect(h.state.editor?.isNew == true)
    }

    @Test func removeChipInTheCardTakesTheLinkFirst() {
        var h = Harness()
        h.newTask()
        h.type("call fri ")
        h.state.pasteIntoDraft(before: "call fri ", after: "call fri " + linear)
        h.state.removeDraftChip()
        #expect(h.state.editor?.draft?.link == nil)
        #expect(h.state.editor?.draft?.chipText == "Fri 11 Dec")
        h.state.removeDraftChip()
        #expect(h.state.editor?.draft?.chipText == nil)
    }

    @Test func closingQuietlyKeepsTheWindowWhereItIs() {
        // Review features should-fix 2 (the follow mutant); since the user's
        // M5 decision no close moves the window.
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.type("call bank fri")
        h.closeQuietly()
        #expect(h.state.view == .inbox)
        #expect(h.due("call bank") == "2026-12-11")
    }

    @Test func openNewCardTakesTheNewDay() {
        // Review features should-fix 2: a day change reaches the open draft.
        var h = Harness()
        h.show(.inbox)
        h.newTask()
        h.dayChanged(2026, 12, 11)
        h.type("review fri")
        #expect(h.state.editor?.draft?.chipText == "Fri 18 Dec")
    }

    @Test func openLinkTargetsAndMenu() {
        var h = Harness()
        h.show(.inbox)
        h.select("acme/api#42 Crash on launch")
        #expect(h.state.links(h.tasks) == [URL(string: "https://github.com/acme/api/issues/42")!])
        #expect(h.state.menuState(h.tasks).openLinkEnabled)
        h.select("Call the bank")
        #expect(h.state.links(h.tasks).isEmpty)
        #expect(!h.state.menuState(h.tasks).openLinkEnabled)
        h.select("acme/api#42 Crash on launch", "Slack message (acme)", "Call the bank")
        #expect(h.state.links(h.tasks).count == 2)
        h.select("acme/api#42 Crash on launch")
        h.popover()
        #expect(!h.state.menuState(h.tasks).openLinkEnabled)
    }
}

/// The fetch's own rules, and the URLSession fetcher against a stub
/// `URLProtocol` (no network).
@Suite(.serialized) struct LinkFetchTests {
    @Test func gate() {
        #expect(LinkFetch.shouldFetch(URL(string: "https://a.com")!, enabled: true))
        #expect(LinkFetch.shouldFetch(URL(string: "HTTP://a.com")!, enabled: true))
        #expect(!LinkFetch.shouldFetch(URL(string: "https://a.com")!, enabled: false))
        #expect(!LinkFetch.shouldFetch(URL(string: "message://%3Ca@b%3E")!, enabled: true))
        #expect(!LinkFetch.shouldFetch(URL(string: "slack://channel?id=1")!, enabled: true))
    }

    @Test func redirectsOnlyToWebSchemes() {
        #expect(LinkFetch.allowsRedirect(to: URL(string: "https://b.com")))
        #expect(!LinkFetch.allowsRedirect(to: URL(string: "file:///etc/passwd")))
        #expect(!LinkFetch.allowsRedirect(to: URL(string: "ftp://b.com")))
        #expect(!LinkFetch.allowsRedirect(to: nil))
        #expect(!LinkFetch.allowsRedirect(to: URL(string: "http://192.168.1.1/admin")))
        #expect(!LinkFetch.allowsRedirect(to: URL(string: "https://nas.local/")))
    }

    @Test func decodeByCharset() {
        #expect(LinkFetch.decode(Data("café".utf8), charset: nil) == "café")
        #expect(LinkFetch.decode(Data([0x63, 0x61, 0x66, 0xE9]), charset: "iso-8859-1") == "café")
        #expect(LinkFetch.decode(Data("x".utf8), charset: "no-such-charset") == nil)
        // Cut mid-character at the cap.
        #expect(LinkFetch.decode(Data("ab".utf8) + Data([0xC3]), charset: "utf-8") == "ab")
    }

    @Test func configurationHasNoCookiesNoCacheAndTheTimeout() {
        let c = LinkFetch.configuration()
        #expect(c.httpCookieStorage == nil)
        #expect(!c.httpShouldSetCookies)
        #expect(c.httpCookieAcceptPolicy == .never)
        #expect(c.urlCache == nil)
        #expect(c.timeoutIntervalForResource == 5)
    }

    /// stub.test resolves to a public address; private.test to a LAN one.
    func fetcher() -> SessionLinkFetcher {
        SessionLinkFetcher(configuration: LinkFetch.configuration(protocolClasses: [StubProtocol.self]),
                           resolve: { $0 == "private.test" ? [[192, 168, 1, 5]] : [[93, 184, 216, 34]] })
    }

    @Test func aPublicNameThatResolvesPrivateIsNotFetched() async {
        StubProtocol.reset()
        #expect(await fetcher().fetch(URL(string: "https://private.test/page")!) == nil)
        #expect(StubProtocol.requests.isEmpty)
    }

    @Test func aRedirectToANameThatResolvesPrivateIsRefused() async {
        StubProtocol.reset()
        let r = await fetcher().fetch(URL(string: "https://stub.test/to-private")!)
        #expect(r?.status == 302)
        #expect(StubProtocol.requests == ["https://stub.test/to-private"])
    }

    @Test func privateAddresses() {
        for a: [UInt8] in [[10, 0, 0, 1], [127, 0, 0, 1], [192, 168, 1, 1], [172, 16, 0, 1], [172, 31, 9, 9], [169, 254, 1, 1],
                           [100, 64, 0, 1], [0, 0, 0, 0], [224, 0, 0, 1], [255, 255, 255, 255]] {
            #expect(LinkRules.isPrivateAddress(a), "\(a)")
        }
        for a: [UInt8] in [[93, 184, 216, 34], [172, 32, 0, 1], [100, 128, 0, 1], [8, 8, 8, 8]] {
            #expect(!LinkRules.isPrivateAddress(a), "\(a)")
        }
        let v6 = { (head: [UInt8], tail: [UInt8]) in head + [UInt8](repeating: 0, count: 16 - head.count - tail.count) + tail }
        #expect(LinkRules.isPrivateAddress(v6([], [1])))                        // ::1
        #expect(LinkRules.isPrivateAddress(v6([], [])))                         // ::
        #expect(LinkRules.isPrivateAddress(v6([0xFC], [1])))                    // fc00::/7
        #expect(LinkRules.isPrivateAddress(v6([0xFD, 0x12], [1])))
        #expect(LinkRules.isPrivateAddress(v6([0xFE, 0x80], [1])))              // fe80::/10
        #expect(LinkRules.isPrivateAddress(v6([], [0xFF, 0xFF, 192, 168, 0, 1]))) // ::ffff:192.168.0.1
        #expect(!LinkRules.isPrivateAddress(v6([0x26, 0x06, 0x47, 0x00], [1]))) // 2606:4700::1
        #expect(!LinkRules.isPrivateAddress(v6([], [0xFF, 0xFF, 8, 8, 8, 8])))
    }

    @Test func fetchesTheHeadAndStatus() async {
        StubProtocol.reset()
        let r = await fetcher().fetch(URL(string: "https://stub.test/page")!)
        #expect(r?.status == 200)
        #expect(r.flatMap(\.html).flatMap(LinkRules.pageTitle) == "Stub page")
        #expect(StubProtocol.requests == ["https://stub.test/page"])
    }

    @Test func stopsAtTheEndOfTheHeadOnAHugeBody() async {
        StubProtocol.reset()
        let r = await fetcher().fetch(URL(string: "https://stub.test/huge")!)
        // Stopped at the first 4 KB chunk that holds </head>, not at the cap.
        #expect(r?.html.map { $0.utf8.count <= 8192 } == true)
        #expect((r?.bytesRead ?? .max) <= 8192)
        #expect(r.flatMap(\.html).flatMap(LinkRules.pageTitle) == "Huge")
    }

    @Test func aHeadWithNoEndIsCutAtTheCap() async {
        StubProtocol.reset()
        let r = await fetcher().fetch(URL(string: "https://stub.test/bighead")!)
        #expect(r?.html?.utf8.count == LinkFetch.maxBytes)
        // Reading stopped at the cap, not at the end of the 2 MB body.
        #expect((r?.bytesRead ?? .max) < LinkFetch.maxBytes + 4096)
    }

    @Test func aNonPageIsNotRead() async {
        StubProtocol.reset()
        let r = await fetcher().fetch(URL(string: "https://stub.test/image")!)
        #expect(r?.status == 200)
        #expect(r?.html == nil)
    }

    @Test func sendsTheNeutralUserAgent() async {
        StubProtocol.reset()
        _ = await fetcher().fetch(URL(string: "https://stub.test/page")!)
        #expect(StubProtocol.agents == [LinkFetch.userAgent])
        #expect(LinkFetch.userAgent.hasSuffix("Safari/605.1.15 Doot/1.0"))
        #expect(!LinkFetch.userAgent.contains("Darwin") && !LinkFetch.userAgent.contains("CFNetwork"))
    }

    @Test func headEndInAnyCaseAndAcrossChunks() {
        #expect(LinkFetch.hasHeadEnd(Data("x</HeAd>".utf8)))
        #expect(!LinkFetch.hasHeadEnd(Data("<head><title>".utf8)))
        let data = Data("aaaa</he".utf8) + Data("ad>".utf8)
        #expect(LinkFetch.hasHeadEnd(data, from: 8))
        #expect(!LinkFetch.hasHeadEnd(Data("</head>zzzzzzzzzzzz".utf8), from: 15))
    }

    @Test func localAndPrivateHostsAreNotFetched() {
        for s in ["http://[::1]/", "http://[fe80::1]/", "http://[fc00::1]/", "http://0x7f.0.0.1/", "http://2130706433/",
                  "http://017700000001/", "http://127.1/", "http://[::ffff:8.8.8.8]/", "http://[64:ff9b::8.8.8.8]/",
                  "https://localhost:8443/", "http://nas/x", "https://nas.local/x", "http://192.168.1.1/admin",
                  "http://[fe80::1]/", "http://10.0.0.2", "https://router.lan", "https://box.home.arpa/", "https://x.internal/"] {
            #expect(LinkRules.isLocalHost(URL(string: s)!), "\(s)")
            #expect(!LinkFetch.shouldFetch(URL(string: s)!, enabled: true), "\(s)")
        }
        for s in ["https://github.com/a", "https://3.basecamp.com/1", "https://localhost.example.com/"] {
            #expect(!LinkRules.isLocalHost(URL(string: s)!), "\(s)")
        }
    }

    @Test func followsAWebRedirectAndReportsWhereItEnded() async {
        StubProtocol.reset()
        let r = await fetcher().fetch(URL(string: "https://stub.test/redirect")!)
        #expect(r?.finalURL?.absoluteString == "https://stub.test/login")
        #expect(StubProtocol.requests == ["https://stub.test/redirect", "https://stub.test/login"])
        #expect(LinkRules.title(clipboard: nil, url: URL(string: "https://stub.test/redirect")!,
                                fetched: r?.html.flatMap(LinkRules.pageTitle), finalURL: r?.finalURL, status: r?.status)
                == "stub.test · redirect")
    }

    @Test func refusesARedirectToAnotherScheme() async {
        StubProtocol.reset()
        let r = await fetcher().fetch(URL(string: "https://stub.test/to-file")!)
        #expect(r?.status == 302)
        #expect(StubProtocol.requests == ["https://stub.test/to-file"])
    }

    @Test func neverFetchesANonWebLink() async {
        StubProtocol.reset()
        #expect(await fetcher().fetch(URL(string: "file:///etc/hosts")!) == nil)
        #expect(StubProtocol.requests.isEmpty)
    }
}

/// Serves fixtures for any host: /page, /huge (a head, then 2 MB), /redirect
/// (302 to /login), /to-file (302 to file:), anything else 404.
final class StubProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var requests: [String] = []
    nonisolated(unsafe) static var agents: [String?] = []
    static func reset() { requests = []; agents = [] }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let client else { return }
        Self.requests.append(url.absoluteString)
        Self.agents.append(request.value(forHTTPHeaderField: "User-Agent"))
        func respond(_ status: Int, _ headers: [String: String] = [:], _ body: Data = Data()) {
            let r = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1",
                                    headerFields: ["Content-Type": "text/html; charset=utf-8"].merging(headers) { $1 })!
            client.urlProtocol(self, didReceive: r, cacheStoragePolicy: .notAllowed)
            client.urlProtocol(self, didLoad: body)
            client.urlProtocolDidFinishLoading(self)
        }
        func redirect(to target: String) {
            let r = HTTPURLResponse(url: url, statusCode: 302, httpVersion: "HTTP/1.1", headerFields: ["Location": target])!
            client.urlProtocol(self, wasRedirectedTo: URLRequest(url: URL(string: target)!), redirectResponse: r)
            // Refused: the redirect response is the answer.
            if !LinkFetch.allowsRedirect(to: URL(string: target)) || target.contains("private.test") {
                client.urlProtocol(self, didReceive: r, cacheStoragePolicy: .notAllowed)
                client.urlProtocolDidFinishLoading(self)
            }
        }
        switch url.path() {
        case "/page": respond(200, [:], Data("<html><head><title>Stub page</title></head><body>x</body></html>".utf8))
        case "/huge": respond(200, [:], Data("<html><head><title>Huge</title></head>".utf8) + Data(repeating: 0x41, count: 2_000_000))
        case "/bighead": respond(200, [:], Data("<html><head><title>Big</title>".utf8) + Data(repeating: 0x41, count: 2_000_000))
        case "/image": respond(200, ["Content-Type": "image/png"], Data(repeating: 0x41, count: 100_000))
        case "/redirect": redirect(to: "https://stub.test/login")
        case "/login": respond(200, [:], Data("<title>Acme</title>".utf8))
        case "/to-file": redirect(to: "file:///etc/hosts")
        case "/to-private": redirect(to: "https://private.test/admin")
        default: respond(404)
        }
    }

    override func stopLoading() {}
}

/// A new task kept in place in each view shows, with its date (user decision, M5).
@MainActor @Suite struct KeptNewTaskTests {
    @Test func keptInTodayShowsUnderTodayWithItsDate() {
        var h = Harness()
        h.newTask()
        h.type("call bank fri")
        h.returnKey()
        #expect(h.rows.contains("call bank"))
        #expect(h.section(of: "call bank") == .today)
        let due = h.record("call bank")!.due!.start(in: h.cal)
        #expect(DateRules.rowDueText(due, status: .todo, section: .today, view: .today, now: h.state.today,
                                     calendar: h.cal, kept: h.state.isKeptInPlace(h.id("call bank")))?.text == "Fri")
    }

    @Test func keptInUpcomingWithTodaysDateShowsInTheFirstSection() {
        var h = Harness()
        h.show(.upcoming)
        h.newTask()
        h.type("send report today")
        h.returnKey()
        #expect(h.due("send report") == "2026-12-10")
        #expect(h.rows.contains("send report"))
        #expect(h.section(of: "send report") != nil)
        #expect(h.counts[2] == 11)
    }
}
