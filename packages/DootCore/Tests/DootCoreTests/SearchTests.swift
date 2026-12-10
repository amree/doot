import Foundation
import Testing
@testable import DootCore

/// PLAN 8.2.1 and RESEARCH Part 4: what matches, the order, the row text.
@Suite struct SearchTests {
    let cal = calendar()
    var now: Date { cal.at(2026, 12, 10, 9) }

    func match(_ q: String, _ title: String, link: String? = nil, note: String = "") -> Bool {
        Search.matches(Search.words(q), title: title, link: link.flatMap(URL.init(string:)), note: note)
    }

    @Test func aWordMatchesAnywhere() { #expect(match("new", "Reply about renewal")) }
    @Test func caseAndAccentsIgnored() {
        #expect(match("resume", "Update résumé"))
        #expect(match("RÉSUMÉ", "update resume"))
    }
    @Test func everyWordMustBeFound() {
        #expect(match("acme api", "acme/api#42 Crash"))
        #expect(!match("acme bank", "acme/api#42 Crash"))
    }
    @Test func wordsMaySplitAcrossTitleLinkAndNote() {
        #expect(match("crash github", "Crash on launch", link: "https://github.com/acme/api/issues/42"))
        #expect(match("plumber Q-2291", "Call the plumber", note: "Quote ref Q-2291"))
    }
    @Test func hostOnlyAndNoteOnlyMatches() {
        #expect(match("basecamp", "Review launch checklist", link: "https://3.basecamp.com/1/todos/789"))
        #expect(match("dev", "Call the plumber", note: "Ask for Dev"))
    }
    @Test func blankQueryIsOff() {
        #expect(Search.words("  \n ").isEmpty)
        #expect(!match("", "anything"))
    }
    @Test func aWordNeverSpansTwoFields() {
        #expect(!match("bankhttps", "Call the bank", link: "https://x.com"))
        #expect(!match("comnote", "T", link: "https://x.com", note: "note"))
    }
    @Test func datesAreNotMatched() { #expect(!match("fri", "Send invoice")) }

    @Test func rangesAreWhatMatched() {
        let text = "Renew domain, renewal"
        let r = Search.ranges(of: ["re", "dom"], in: text).map { String(text[$0]) }
        #expect(r == ["Re", "re", "dom"])
        let accented = "Update résumé"
        #expect(Search.ranges(of: ["resume"], in: accented).map { String(accented[$0]) } == ["résumé"])
    }

    @Test func countText() {
        #expect([0, 1, 4].map(Search.countText) == ["No results", "1 result", "4 results"])
    }

    @Test func liveFirstByDueThenDoneNewestFirstEachOnce() {
        let day = { (d: Int) in self.cal.at(2026, 12, d) }
        let t = { (s: Status, due: Date?, created: Int, done: Date?) in
            TaskInfo(id: UUID(), status: s, due: due, createdAt: Date(timeIntervalSince1970: Double(created)), completedAt: done)
        }
        let undated = t(.todo, nil, 1, nil)
        let late = t(.todo, day(8), 2, nil)
        let soon = t(.todo, day(12), 3, nil)
        let doneToday = t(.done, day(10), 4, now)
        let doneTue = t(.done, day(8), 5, day(8).addingTimeInterval(3600))
        let doneWed = t(.done, day(9), 6, day(9).addingTimeInterval(3600))
        let s = ViewRules.searchSections(tasks: [doneTue, undated, soon, doneToday, doneWed, late], now: now, calendar: cal)
        #expect(s.map(\.kind) == [.plain, .done])
        #expect(s[0].ids == [late.id, doneToday.id, soon.id, undated.id])
        #expect(s[1].ids == [doneWed.id, doneTue.id])
        #expect(Set(s.flatMap(\.ids)).count == 6)
        #expect(ViewRules.searchSections(tasks: [], now: now, calendar: cal).isEmpty)
    }

    @Test func rowTextSaysWhereItLives() {
        let text = { (due: Date?, s: Status, done: Date?, k: ListSection.Kind) in
            DateRules.searchRowText(due, status: s, completedAt: done, section: k, now: self.now, calendar: self.cal)?.text
        }
        #expect(text(nil, .todo, nil, .plain) == "Inbox")
        #expect(text(cal.at(2026, 12, 8), .todo, nil, .plain) == "2d late")
        #expect(text(cal.at(2026, 12, 10), .todo, nil, .plain) == "Today")
        #expect(text(cal.at(2026, 12, 12), .todo, nil, .plain) == "Sat")
        #expect(text(cal.at(2027, 1, 4), .todo, nil, .plain) == "Mon 4 Jan")
        #expect(text(cal.at(2026, 12, 8), .done, cal.at(2026, 12, 9, 8), .done) == "Wed 9 Dec")
    }

    @Test func rowLabelSaysPlaceNoteAndCompletion() {
        #expect(RowLabel.text(title: "Call", status: .todo, due: "Inbox", hasLink: false) == "Call, to do, in Inbox")
        #expect(RowLabel.text(title: "Order", status: .done, due: "Wed 9 Dec", hasLink: false, completed: true)
            == "Order, done, completed Wed 9 Dec")
        #expect(RowLabel.text(title: "Plumber", status: .todo, due: nil, hasLink: true, hasNote: true)
            == "Plumber, to do, has note, has link")
    }

    /// RESEARCH Part 4, 7: a slow rewrite fails the suite. 10,000 tasks,
    /// matched, grouped and sorted, within 50 ms (loose in a debug build).
    @Test func tenThousandTasksQuickly() {
        let words = Search.words("renew ins")
        let tasks = (0..<10_000).map { i in
            TaskRecord(title: i % 7 == 0 ? "Renew insurance \(i)" : "Task number \(i) about something",
                       status: i % 5 == 0 ? .done : .todo, due: i % 3 == 0 ? nil : CalendarDay(year: 2026, month: 12, day: 1 + i % 28),
                       url: URL(string: "https://example.com/items/\(i)"), createdAt: Date(timeIntervalSince1970: Double(i)),
                       completedAt: i % 5 == 0 ? Date(timeIntervalSince1970: Double(i)) : nil, note: "note \(i)")
        }
        let clock = ContinuousClock()
        var found: [ListSection] = []
        // The best of three, under a bound that catches a wrong algorithm, not a
        // loaded machine: with every core busy one run took 93 ms (review fixes-1, 5).
        let elapsed = (0..<3).map { _ in clock.measure {
            let infos = tasks.filter { Search.matches(words, title: $0.title, link: $0.url, note: $0.note) }
                .map { TaskInfo(id: $0.id, status: $0.status, due: $0.due?.start(in: cal), createdAt: $0.createdAt,
                                completedAt: $0.completedAt) }
            found = ViewRules.searchSections(tasks: infos, now: now, calendar: cal)
        } }.min()!
        #expect(found.flatMap(\.ids).count == 1_429)
        #expect(elapsed < .milliseconds(500), "took \(elapsed)")
    }
}

@Suite struct SearchToolbarTests {
    @Test func collapsesOnlyWhenNarrowIdleAndEmpty() {
        let wide = SearchToolbar.collapseBelow, narrow = SearchToolbar.collapseBelow - 1
        #expect(SearchToolbar.showsField(listWidth: wide, query: "", active: false))
        #expect(!SearchToolbar.showsField(listWidth: narrow, query: "", active: false))
        // ⌘F or a click expands it; typed words keep it open after focus leaves (↓ into the results).
        #expect(SearchToolbar.showsField(listWidth: narrow, query: "", active: true))
        #expect(SearchToolbar.showsField(listWidth: narrow, query: "milk", active: false))
        // Spaces are no search: nothing would collapse it again (review fixes-1, 2).
        #expect(!SearchToolbar.showsField(listWidth: narrow, query: "  ", active: false))
    }

    @Test func narrowerFieldWhenExpandedInANarrowWindow() {
        #expect(SearchToolbar.fieldWidth(listWidth: SearchToolbar.collapseBelow) == SearchToolbar.wideField)
        #expect(SearchToolbar.fieldWidth(listWidth: SearchToolbar.collapseBelow - 1) == SearchToolbar.narrowField)
    }
}
