import Foundation
import Testing
@testable import DootCore

/// The date popover. Today is Thursday 10 December 2026; presets Today,
/// Tomorrow, Next week, Next month, No date.
@MainActor @Suite struct DatePopoverStateTests {
    let cal = calendar()
    var today: Date { cal.at(2026, 12, 10, 9) }
    func popover() -> DatePopoverState { DatePopoverState(today: today, calendar: cal) }

    func typed(_ text: String) -> DatePopoverState {
        var p = popover()
        p.type(text)
        return p
    }

    @Test func downDownSubmitPicksTomorrow() {
        var p = popover()
        #expect(p.submit() == .beep)
        let moves = [p.down(), p.down()]
        #expect(moves == [false, false])
        #expect(p.highlight == 1)
        #expect(p.submit() == .date(cal.at(2026, 12, 11)))
    }

    @Test(arguments: [("tom", 1), ("next m", 3), ("no", 4), ("To", 0)])
    func prefixPicksPreset(text: String, index: Int) {
        let p = typed(text)
        #expect(p.highlight == index)
        #expect(p.parsed == nil)
    }

    @Test func noDatePresetClears() {
        #expect(typed("no").submit() == .date(nil))
        #expect(typed("next m").submit() == .date(cal.at(2027, 1, 1)))
    }

    @Test func parsedDateThatIsAPresetHighlightsIt() {
        let p = typed("tomorrow")
        #expect(p.highlight == 1)
        #expect(p.parsed == nil)
        #expect(p.shown == cal.at(2026, 12, 11))
    }

    @Test(arguments: [("next fri", 18), ("in 3 days", 13), ("dec 24", 24), ("sat", 12)])
    func parsedDateShowsDay(text: String, day: Int) {
        let p = typed(text)
        #expect(p.highlight == nil)
        #expect(p.parsed == cal.at(2026, 12, day))
        #expect(p.shown == cal.at(2026, 12, day))
        #expect(p.submit() == .date(cal.at(2026, 12, day)))
    }

    @Test func unreadableTextBeeps() {
        let p = typed("blah")
        #expect(p.highlight == nil)
        #expect(p.shown == nil)
        #expect(p.submit() == .beep)
    }

    @Test func downPastLastPresetMovesToCalendar() {
        var p = popover()
        let moves = (0..<5).map { _ in p.down() }
        #expect(moves == [false, false, false, false, false])
        #expect(p.highlight == 4)
        let last = p.down()
        #expect(last)
        #expect(p.highlight == nil)
    }

    @Test func upWithNoHighlightGoesToLast() {
        var p = popover()
        p.up()
        #expect(p.highlight == 4)
    }

    @Test func upClampsAtFirst() {
        var p = popover()
        _ = p.down()
        p.up()
        p.up()
        #expect(p.highlight == 0)
    }

    @Test func backFromCalendarHighlightsLastPreset() {
        var p = popover()
        p.backFromCalendar()
        #expect(p.highlight == 4)
        p.up()
        #expect(p.submit() == .date(cal.at(2027, 1, 1)))
    }

    @Test func upLeavesCalendarOnlyFromFirstWeek() {
        #expect(DatePopoverState.upLeavesCalendar(day: cal.at(2026, 12, 4), calendar: cal))
        #expect(!DatePopoverState.upLeavesCalendar(day: cal.at(2026, 12, 11), calendar: cal))
    }

    @Test func initialDayIsDueElseToday() {
        #expect(DatePopoverState.initialDay(due: cal.at(2026, 12, 24), today: today, calendar: cal) == cal.at(2026, 12, 24))
        #expect(DatePopoverState.initialDay(due: nil, today: today, calendar: cal) == cal.at(2026, 12, 10))
    }

    @Test func clickInShownMonthPicks() {
        #expect(DatePopoverState.clickPicks(old: cal.at(2026, 12, 11), new: cal.at(2026, 12, 19), isClick: true, calendar: cal))
    }

    @Test func monthChangeDoesNotPick() {
        #expect(!DatePopoverState.clickPicks(old: cal.at(2026, 12, 11), new: cal.at(2027, 1, 11), isClick: true, calendar: cal))
    }

    @Test func arrowMoveDoesNotPick() {
        #expect(!DatePopoverState.clickPicks(old: cal.at(2026, 12, 11), new: cal.at(2026, 12, 12), isClick: false, calendar: cal))
    }
}
