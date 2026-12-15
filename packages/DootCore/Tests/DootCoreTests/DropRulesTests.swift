import Foundation
import Testing
@testable import DootCore

@Suite struct DropRulesTests {
    @Test func onlyTheInboxAndAnytimeTakeDrops() {
        #expect(ViewKind.allCases.filter(DropRules.takesDrops) == [.inbox, .anytime])
    }

    @Test func beforeOrAfterARow() {
        #expect(DropRules.before(y: 10, height: 32))
        #expect(!DropRules.before(y: 16, height: 32))
        #expect(!DropRules.before(y: 30, height: 32))
    }

    @Test func aDropIsAMove() {
        let ids = (0..<4).map { _ in UUID() }
        let m = DropRules.move(dragged: [ids[3]], onto: ids[0], before: true, in: ids)
        #expect(m?.from == IndexSet([3]))
        #expect(m?.to == 0)
        #expect(DropRules.move(dragged: [ids[0]], onto: ids[2], before: false, in: ids)?.to == 3)
        // From another section: nothing.
        #expect(DropRules.move(dragged: [UUID()], onto: ids[1], before: true, in: ids) == nil)
        #expect(DropRules.move(dragged: [ids[0]], onto: UUID(), before: true, in: ids) == nil)
    }

    @Test func previewBadge() {
        #expect(DropRules.previewBadge(count: 1) == nil)
        #expect(DropRules.previewBadge(count: 3) == "+2")
    }

    @Test func aPressBecomesADragAfterFourPointsAnyWay() {
        #expect(!DropRules.isDrag(dx: 0, dy: 0))
        #expect(!DropRules.isDrag(dx: 2, dy: -3))
        #expect(DropRules.isDrag(dx: 0, dy: 4))
        #expect(DropRules.isDrag(dx: 0, dy: -6))
        #expect(DropRules.isDrag(dx: -4, dy: 0))
    }

    @Test func theCardIsUnderThePointer() {
        let o = DropRules.cardOrigin(grab: (x: 100, y: 50), height: 28)
        #expect(o.x == 76 && o.y == 36)
        // The pointer is inside a 200 x 28 card.
        #expect((o.x...o.x + 200).contains(100) && (o.y...o.y + 28).contains(50))
    }
}
