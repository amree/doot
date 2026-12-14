import Foundation
import Testing
@testable import DootCore

/// Today stays manageable (Fable workflow review gap 3, 2026-12-15).
@MainActor @Suite struct TodayManageableTests {
    /// ⇧⌘T on selected overdue rows: only those go to tomorrow, one step;
    /// Reschedule is still all at once.
    @Test func dueTomorrowOnSelectedOverdueRows() {
        var h = Harness(seed: false)
        let t = h.clock
        h.tasks = [TaskRecord(title: "Late A", due: h.day(2026, 12, 8), createdAt: t),
                   TaskRecord(title: "Late B", due: h.day(2026, 12, 9), createdAt: t + 1),
                   TaskRecord(title: "Late C", due: h.day(2026, 12, 9), createdAt: t + 2)]
        h.select("Late A", "Late C")
        h.dueTomorrow()
        #expect(h.due("Late A") == "2026-12-11")
        #expect(h.due("Late C") == "2026-12-11")
        #expect(h.due("Late B") == "2026-12-09")
        #expect(h.undos.count == 1)
        #expect(h.rows == ["Late B"])
        #expect(h.selected == ["Late B"])
        h.undo()
        #expect(h.rows.count == 3)
    }

    @Test func contextMenuOffersDueTomorrowAndPlan() {
        let cmds = ShortcutMap.contextCommands(inRecentlyDeleted: false)
        #expect(cmds.contains(.dueTomorrow))
        #expect(cmds.contains(.planToday))
        #expect(ShortcutMap.primary(.dueTomorrow) == "⇧⌘T")
    }

    @Test func todayHeadersCountTheirOpenRows() {
        let h = Harness()
        let counts = h.state.sections(h.tasks).map { h.state.headerCount($0, h.tasks) }
        // In progress 1, Overdue 1, Today 2 (Book dentist is done).
        #expect(counts == [1, 1, 2])
    }

    @Test func noCountsOutsideToday() {
        var h = Harness()
        h.show(.upcoming)
        #expect(h.state.sections(h.tasks).allSatisfy { h.state.headerCount($0, h.tasks) == nil })
        h.show(.all)
        #expect(h.state.sections(h.tasks).allSatisfy { h.state.headerCount($0, h.tasks) == nil })
        h.show(.today)
        h.run { $0.setQuery("a", $1) }
        #expect(h.state.sections(h.tasks).allSatisfy { h.state.headerCount($0, h.tasks) == nil })
    }
}
