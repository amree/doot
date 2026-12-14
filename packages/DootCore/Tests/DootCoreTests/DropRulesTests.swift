import Foundation
import Testing
@testable import DootCore

@Suite struct DropRulesTests {
    let rows: [(kind: ViewKind, centerY: Double)] = [(.inbox, 14), (.today, 58), (.upcoming, 86), (.anytime, 114), (.done, 158)]

    /// The whole row is the target: top, middle and bottom of Anytime's.
    @Test func theWholeSidebarRowTakesTheDrop() {
        for y in [101.0, 114, 127] { #expect(DropRules.sidebarTarget(y: y, rows: rows) == .anytime, "\(y)") }
        #expect(DropRules.sidebarTarget(y: 2, rows: rows) == .inbox)
        #expect(DropRules.sidebarTarget(y: 27, rows: rows) == .inbox)
        #expect(DropRules.sidebarTarget(y: 28, rows: rows) == .inbox)
    }

    /// Review 7: the reach is half the row pitch; edges and the gap between groups.
    @Test func rowEdgesAndGaps() {
        // Anytime's band is 100...128 (pitch 28); on the edge with Upcoming the row below wins.
        #expect(DropRules.sidebarTarget(y: 100, rows: rows) == .anytime)
        #expect(DropRules.sidebarTarget(y: 128, rows: rows) == .anytime)
        #expect(DropRules.sidebarTarget(y: 129, rows: rows) == nil)
        // Between the Inbox's group and Today's (centres 14 and 58): no row.
        #expect(DropRules.sidebarTarget(y: 36, rows: rows) == nil)
    }

    @Test func otherRowsAndGapsTakeNothing() {
        #expect(DropRules.sidebarTarget(y: 58, rows: rows) == nil)
        #expect(DropRules.sidebarTarget(y: 86, rows: rows) == nil)
        #expect(DropRules.sidebarTarget(y: 158, rows: rows) == nil)
        #expect(DropRules.sidebarTarget(y: 300, rows: rows) == nil)
        #expect(DropRules.sidebarTarget(y: 50, rows: []) == nil)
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
