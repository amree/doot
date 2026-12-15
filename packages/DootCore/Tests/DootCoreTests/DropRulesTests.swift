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
}
