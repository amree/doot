import Foundation
import Testing
@testable import DootCore

@Suite struct ListRulesTests {
    let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Kuala_Lumpur")!
        return c
    }()
    func date(_ day: Int, _ hour: Int) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    @Test func doneStaysVisibleUntilTheEndOfItsDay() {
        let now = date(10, 23)
        #expect(ListRules.isVisible(status: .todo, completedAt: nil, now: now, calendar: cal))
        #expect(ListRules.isVisible(status: .inProgress, completedAt: nil, now: now, calendar: cal))
        #expect(ListRules.isVisible(status: .done, completedAt: date(10, 0), now: now, calendar: cal))
        #expect(!ListRules.isVisible(status: .done, completedAt: date(9, 23), now: now, calendar: cal))
        #expect(!ListRules.isVisible(status: .done, completedAt: nil, now: now, calendar: cal))
    }

    @Test func orderIsDueThenUndatedThenOldestFirst() {
        let a = date(1, 9), b = date(2, 9)
        #expect(ListRules.precedes(due: a, createdAt: b, due: b, createdAt: a))
        #expect(ListRules.precedes(due: b, createdAt: b, due: nil, createdAt: a))
        #expect(!ListRules.precedes(due: nil, createdAt: a, due: b, createdAt: b))
        #expect(ListRules.precedes(due: nil, createdAt: a, due: nil, createdAt: b))
        #expect(ListRules.precedes(due: a, createdAt: a, due: a, createdAt: b))
        #expect(!ListRules.precedes(due: nil, createdAt: a, due: nil, createdAt: a))
    }

    @Test func deleteSelectsNextThenPrevious() {
        let order = ["a", "b", "c", "d"]
        #expect(ListRules.selection(afterRemoving: ["b"], from: order) == "c")
        #expect(ListRules.selection(afterRemoving: ["b", "c"], from: order) == "d")
        #expect(ListRules.selection(afterRemoving: ["a", "c"], from: order) == "d")
        #expect(ListRules.selection(afterRemoving: ["d"], from: order) == "c")
        #expect(ListRules.selection(afterRemoving: ["c", "d"], from: order) == "b")
        #expect(ListRules.selection(afterRemoving: Set(order), from: order) == nil)
        #expect(ListRules.selection(afterRemoving: ["x"], from: order) == nil)
    }

    @Test func listAlwaysHasASelectionWhenItHasRows() {
        #expect(ListRules.ensureSelection(["b", "x"], in: ["a", "b"]) == ["b"])
        #expect(ListRules.ensureSelection(["x"], in: ["a", "b"]) == ["a"])
        #expect(ListRules.ensureSelection([], in: ["a", "b"]) == ["a"])
        #expect(ListRules.ensureSelection(["x"], in: [String]()) == [])
    }

    @Test func jAndKMoveOneRowAndStopAtTheEnds() {
        let order = ["a", "b", "c"]
        #expect(ListRules.move(["a"], in: order, by: 1) == "b")
        #expect(ListRules.move(["c"], in: order, by: 1) == "c")
        #expect(ListRules.move(["a"], in: order, by: -1) == "a")
        #expect(ListRules.move(["a", "b"], in: order, by: 1) == "c")
        #expect(ListRules.move(["b", "c"], in: order, by: -1) == "a")
        #expect(ListRules.move([], in: order, by: 1) == "a")
        #expect(ListRules.move(["a"], in: [String](), by: 1) == nil)
    }

    @Test func linkChipUsesTheRowsHostLabel() {
        #expect(ListRules.linkChipLabel(URL(string: "https://www.github.com/a")) == "github.com/a")
        #expect(ListRules.linkChipLabel(URL(string: "https://3.basecamp.com/1/buckets/2/todos/7")) == "basecamp.com/…/todos/7")
        #expect(ListRules.linkChipLabel(URL(string: "message://%3Cabc@x%3E")) == "Mail")
        #expect(ListRules.linkChipLabel(nil) == nil)
    }
}
