import Foundation
import Testing
@testable import DootCore

/// Recently Deleted (user request 2026-12-10): the 30-day rule, the view,
/// Recover, Delete Immediately, Empty, and deleted tasks kept out of
/// everything else.
@Suite struct RecentlyDeletedRuleTests {
    let cal = calendar()

    @Test func daysLeftCountsCalendarDaysFromThirty() {
        let deleted = cal.at(2026, 12, 10, 23)
        let left = { (y: Int, m: Int, d: Int, h: Int) in
            RecentlyDeleted.daysLeft(deletedAt: deleted, now: cal.at(y, m, d, h), calendar: cal)
        }
        #expect(left(2026, 12, 10, 23) == 30)
        // Midnight ticks it over, an hour later.
        #expect(left(2026, 12, 11, 0) == 29)
        #expect(left(2027, 1, 8, 9) == 1)
        #expect(left(2027, 1, 9, 0) == 0)
        #expect(left(2027, 3, 1, 9) == 0)
        // The clock moved back past the deletion: still 30, never more.
        #expect(left(2026, 11, 1, 9) == 30)
    }

    @Test func purgeOnlyOnALaterCalendarDay() {
        let day = { (d: Int) in CalendarDay(year: 2026, month: 12, day: d) }
        #expect(RecentlyDeleted.purgeDue(lastPurge: nil, today: day(10)))
        #expect(!RecentlyDeleted.purgeDue(lastPurge: day(10), today: day(10)))
        #expect(RecentlyDeleted.purgeDue(lastPurge: day(10), today: day(11)))
        // The clock moved back a day: no purge.
        #expect(!RecentlyDeleted.purgeDue(lastPurge: day(10), today: day(9)))
        #expect(RecentlyDeleted.purgeDue(lastPurge: day(31), today: CalendarDay(year: 2027, month: 1, day: 1)))
    }

    @Test func anUndoStepNamesItsTasks() {
        let a = TaskRecord(title: "a", createdAt: .now), b = TaskRecord(title: "b", createdAt: .now), c = UUID()
        let step = UndoStep(name: "x", parts: [.restore([a]), .reinsert([b]), .remove([c])])
        #expect(step.ids == [a.id, b.id, c])
    }

    @Test func searchSaysRecentlyDeletedThere() {
        #expect(Search.placeholder(in: .deleted) == "Search Recently Deleted")
        #expect(Search.title(in: .deleted) == "Search Recently Deleted")
        #expect(Search.placeholder(in: .inbox) == "Search all tasks")
        #expect(Search.title(in: .today) == "Search")
        #expect(MenuState(view: .deleted, searching: true).isChecked(.deleted))
        #expect(!MenuState(view: .inbox, searching: true).isChecked(.inbox))
    }

    @Test func daysLeftText() {
        #expect(RecentlyDeleted.daysLeftText(30) == "30 days")
        #expect(RecentlyDeleted.daysLeftText(29) == "29 days")
        #expect(RecentlyDeleted.daysLeftText(1) == "1 day")
    }

    @Test func expiredAreTheDeletedWhoseThirtyDaysAreUp() {
        let now = cal.at(2027, 1, 9, 9)
        let old = TaskRecord(title: "old", createdAt: now, deletedAt: cal.at(2026, 12, 10, 8))
        let recent = TaskRecord(title: "recent", createdAt: now, deletedAt: cal.at(2026, 12, 11, 8))
        let live = TaskRecord(title: "live", createdAt: cal.at(2026, 1, 1))
        #expect(RecentlyDeleted.expired([old, recent, live], now: now, calendar: cal) == [old.id])
    }

    @Test func voiceOverSaysDaysLeft() {
        #expect(RowLabel.text(title: "Call the bank", status: .todo, due: "Today", hasLink: true, daysLeft: 29)
            == "Call the bank, to do, deleted, 29 days left, has link")
    }

    @Test func confirmationsNameWhatGoes() {
        let one = RecentlyDeleted.deleteImmediately(count: 1, title: "Call the bank")
        #expect(one.message == "Delete “Call the bank” immediately?")
        #expect(one.info == "You can’t undo this action.")
        #expect(one.button == "Delete")
        #expect(RecentlyDeleted.deleteImmediately(count: 3, title: nil).message == "Delete these 3 tasks immediately?")
        #expect(RecentlyDeleted.empty(count: 4).message == "Permanently delete all 4 tasks in Recently Deleted?")
        #expect(RecentlyDeleted.empty(count: 1).message == "Permanently delete 1 task in Recently Deleted?")
        #expect(RecentlyDeleted.empty(count: 4).button == "Empty")
    }

    @Test func aDeletedTaskLivesOnlyInRecentlyDeleted() {
        let now = cal.at(2026, 12, 10, 9)
        let info = { (status: Status, due: Date?) in
            TaskInfo(id: UUID(), status: status, due: due, createdAt: now, completedAt: status == .done ? now : nil,
                     keptIn: .inbox, deletedAt: now)
        }
        let tasks = [info(.inProgress, now), info(.done, now), info(.todo, nil), info(.todo, cal.at(2026, 12, 1))]
        for t in tasks { #expect(ViewRules.home(t, now: now, calendar: cal) == .deleted) }
        for kind in [ViewKind.inbox, .today, .upcoming, .anytime, .done, .all] {
            #expect(ViewRules.sections(kind, tasks: tasks, now: now, calendar: cal).isEmpty)
        }
        #expect(ViewRules.sections(.deleted, tasks: tasks, now: now, calendar: cal).flatMap(\.ids).count == 4)
        #expect(ViewKind.allCases.map { ViewRules.count($0, tasks: tasks, now: now, calendar: cal) } == [0, 0, 0, 0, nil, 0, 4])
        #expect(!tasks.contains { ViewRules.isOverdue($0, now: now, calendar: cal) })
        // Undo never switches to Recently Deleted to show what it touched.
        #expect(ViewRules.view(showing: Set(tasks.map(\.id)), tasks: tasks, now: now, calendar: cal) == nil)
    }
}

@MainActor
@Suite struct RecentlyDeletedListTests {
    @Test func deleteMovesToRecentlyDeletedWithEveryField() {
        var h = Harness()
        h.show(.inbox)
        let before = h.record("acme/api#42 Crash on launch")!
        h.delete()
        #expect(h.rows == ["Slack message (acme)", "Call the bank"])
        #expect(h.undoName == "Undo Delete Task")
        let after = h.record("acme/api#42 Crash on launch")!
        #expect(after.deletedAt != nil)
        var deleted = before
        deleted.deletedAt = after.deletedAt
        #expect(after == deleted)
        #expect(h.rows(.deleted) == ["acme/api#42 Crash on launch"])
        #expect(h.state.count(.deleted, h.tasks) == 1)
        #expect(h.counts == [2, 4, 10])
    }

    @Test func undoPutsItBackAndRedoStaysInTheView() {
        var h = Harness()
        h.show(.inbox)
        let before = h.record("Call the bank")
        h.select("Call the bank")
        h.delete()
        h.undo()
        #expect(h.record("Call the bank") == before)
        #expect(h.selected == ["Call the bank"])
        h.redo()
        #expect(h.isDeleted("Call the bank"))
        #expect(h.state.view == .inbox)
        // From another view, undo goes to the task's home, never Recently Deleted.
        h.show(.today)
        h.undo()
        #expect(h.state.view == .inbox)
        #expect(h.selected == ["Call the bank"])
    }

    @Test func recentlyDeletedListsLastDeletedFirst() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.delete()
        h.select("acme/api#42 Crash on launch")
        h.delete()
        h.show(.done)
        h.select("Order new keyboard")
        h.delete()
        h.show(.deleted)
        #expect(h.rows == ["Order new keyboard", "acme/api#42 Crash on launch", "Call the bank"])
        #expect(h.selected == ["Order new keyboard"])
    }

    @Test func recoverGoesHomeWithEveryFieldAndStaysHere() {
        var h = Harness()
        let titles = ["Call the bank", "Send November invoice", "Draft Q1 plan", "Order new keyboard", "ENG-482 Fix webhook retry"]
        let before = titles.map { h.record($0)! }
        h.show(.inbox); h.select("Call the bank"); h.delete()
        h.show(.today); h.select("Send November invoice", "ENG-482 Fix webhook retry"); h.delete()
        h.show(.upcoming); h.select("Draft Q1 plan"); h.delete()
        h.show(.done); h.select("Order new keyboard"); h.delete()
        h.show(.deleted)
        h.selectAll()
        h.recover()
        #expect(h.undoName == "Undo Recover 5 Tasks")
        // Every field back; only the place is new (it lands last at home).
        #expect(titles.map { var r = h.record($0)!; r.sortIndex = nil; return r } == before)
        #expect(h.state.view == .deleted)
        #expect(h.rows.isEmpty)
        #expect(h.rows(.inbox).contains("Call the bank"))
        #expect(h.rows(.today).contains("Send November invoice"))
        #expect(h.rows(.today).contains("ENG-482 Fix webhook retry"))
        #expect(h.rows(.upcoming).contains("Draft Q1 plan"))
        #expect(h.rows(.done).contains("Order new keyboard"))
        h.undo()
        #expect(h.rows.count == 5)
    }

    @Test func recoverOneHandsTheSelectionOn() {
        var h = Harness()
        h.show(.inbox)
        h.selectAll()
        h.delete()
        h.show(.deleted)
        #expect(h.rows.count == 3)
        let first = h.rows[0]
        h.select(first)
        h.recover()
        #expect(h.undoName == "Undo Recover Task")
        #expect(h.selected == [h.rows[0]])
        #expect(!h.isDeleted(first))
    }

    @Test func commandDeleteIsRecoverInRecentlyDeleted() {
        var h = Harness()
        h.show(.inbox)
        h.run { [clock = h.clock] in $0.deleteOrRecover(now: clock, $1) }
        #expect(h.isDeleted("acme/api#42 Crash on launch"))
        #expect(h.undoName == "Undo Delete Task")
        h.show(.deleted)
        h.run { [clock = h.clock] in $0.deleteOrRecover(now: clock, $1) }
        #expect(!h.isDeleted("acme/api#42 Crash on launch"))
        #expect(h.undoName == "Undo Recover Task")
    }

    @Test func deleteImmediatelyIsPermanentAndClearsUndo() {
        var h = Harness()
        h.show(.inbox)
        h.selectAll()
        h.delete()
        h.show(.deleted)
        h.select("Slack message (acme)")
        #expect(h.state.deleteKeyConfirms(h.tasks))
        h.deleteImmediately()
        #expect(h.record("Slack message (acme)") == nil)
        #expect(h.last.clearsUndo)
        #expect(h.last.undo == nil)
        #expect(h.rows.count == 2)
        #expect(h.selected.count == 1)
    }

    @Test func deleteImmediatelyNeverTouchesALiveTask() {
        var h = Harness()
        h.show(.inbox)
        h.deleteImmediately()
        #expect(h.last == ListEffect())
        #expect(h.tasks.count == 20)
        #expect(!h.state.deleteKeyConfirms(h.tasks))
    }

    @Test func emptyRemovesEveryDeletedTaskOnly() {
        var h = Harness()
        h.show(.inbox)
        h.selectAll()
        h.delete()
        h.show(.today)
        h.emptyRecentlyDeleted()
        #expect(h.tasks.count == 17)
        #expect(!h.tasks.contains { $0.isDeleted })
        #expect(h.last.clearsUndo)
        #expect(h.counts == [0, 4, 10])
        h.emptyRecentlyDeleted()
        #expect(h.last == ListEffect())
    }

    @Test func purgeOnTheThirtiethDay() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.delete()
        h.dayChanged(2027, 1, 8)
        h.purge()
        #expect(h.isDeleted("Call the bank"))
        #expect(h.last == ListEffect())
        h.dayChanged(2027, 1, 9)
        h.purge()
        #expect(h.record("Call the bank") == nil)
        // The undo history stays (review trash.md should-fix 4).
        #expect(!h.last.clearsUndo)
    }

    @Test func purgeSkipsWhatAnUndoStepStillNames() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.delete()
        let named = h.undos.last!.ids
        h.dayChanged(2027, 1, 9)
        h.purge(keeping: named)
        #expect(h.isDeleted("Call the bank"))
        #expect(h.last == ListEffect())
        h.purge()
        #expect(h.record("Call the bank") == nil)
    }

    // Review trash.md must-fix 1: the sheet acts only on what it named.
    @Test func deleteImmediatelyConfirmsOnlyWhatItAskedAbout() {
        var h = Harness()
        h.show(.inbox)
        h.select("Slack message (acme)", "acme/api#42 Crash on launch")
        h.delete()
        h.show(.deleted)
        h.select("Slack message (acme)")
        let ask = h.state.askDeleteImmediately(h.tasks)
        #expect(ask?.message == "Delete “Slack message (acme)” immediately?")
        #expect(h.state.menuState(h.tasks).confirming)
        // ⌘⌫ (Recover) and ⌘1 under the sheet do nothing.
        h.recover()
        h.show(.inbox)
        #expect(h.isDeleted("Slack message (acme)"))
        #expect(h.state.view == .deleted)
        // Even if the selection moves, the confirm erases only what it named.
        h.select("acme/api#42 Crash on launch")
        h.confirm()
        #expect(h.record("Slack message (acme)") == nil)
        #expect(h.isDeleted("acme/api#42 Crash on launch"))
        #expect(!h.state.menuState(h.tasks).confirming)
    }

    @Test func emptyConfirmsOnlyWhatWasThereWhenAsked() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.delete()
        #expect(h.state.askEmpty(h.tasks)?.message == "Permanently delete 1 task in Recently Deleted?")
        // ⌘⌫ under the sheet: Delete is off, and the command does nothing.
        #expect(!h.state.menuState(h.tasks).deleteEnabled)
        h.select("Slack message (acme)")
        h.delete()
        #expect(!h.isDeleted("Slack message (acme)"))
        h.confirm()
        #expect(h.record("Call the bank") == nil)
        #expect(h.record("Slack message (acme)") != nil)
    }

    @Test func cancelLetsCommandsRunAgain() {
        var h = Harness()
        h.show(.inbox)
        h.delete()
        _ = h.state.askEmpty(h.tasks)
        #expect(h.state.askEmpty(h.tasks) == nil)
        h.state.cancelConfirmation()
        h.confirm()
        #expect(h.state.count(.deleted, h.tasks) == 1)
        h.delete()
        #expect(h.state.count(.deleted, h.tasks) == 2)
    }

    @Test func deletedTasksAreReadOnly() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.delete()
        h.show(.deleted)
        let deleted = h.record("Call the bank")
        h.space()
        h.p()
        h.dueToday()
        h.status(.done)
        h.open()
        h.popover()
        h.reschedule()
        #expect(h.record("Call the bank") == deleted)
        #expect(h.editing == nil)
        #expect(h.state.datePopoverID == nil)
        #expect(h.state.links(h.tasks).isEmpty)
        // ⌫ and ⌘⌫ (Delete) leave a deleted task alone: it is already there.
        h.delete()
        #expect(h.record("Call the bank") == deleted)
    }

    @Test func newTaskFromRecentlyDeletedGoesToTheInbox() {
        var h = Harness()
        h.show(.deleted)
        h.newTask()
        #expect(h.state.view == .inbox)
        #expect(h.state.editor?.isNew == true)
    }

    @Test func searchLeavesDeletedOutExceptInRecentlyDeleted() {
        var h = Harness()
        h.show(.upcoming)
        h.select("Renew car insurance")
        h.delete()
        h.search("renew")
        #expect(!h.rows.contains("Renew car insurance"))
        #expect(h.rows.contains("Renew passport"))
        h.search("")
        h.show(.deleted)
        h.search("renew")
        #expect(h.rows == ["Renew car insurance"])
        #expect(h.sections == [.plain])
    }

    @Test func doneSubtitleLeavesDeletedOut() {
        var h = Harness()
        h.show(.done)
        #expect(h.state.subtitle(h.tasks) == "3 completed")
        h.delete()
        #expect(h.state.subtitle(h.tasks) == "2 completed")
        h.show(.deleted)
        #expect(h.state.subtitle(h.tasks) == "Deleted after 30 days")
    }

    @Test func overdueAndMenusIgnoreDeleted() {
        var h = Harness()
        h.show(.today)
        h.select("Reply to landlord about renewal")
        h.delete()
        #expect(!h.state.hasOverdue(h.tasks))
        h.show(.deleted)
        let menu = h.state.menuState(h.tasks)
        #expect(menu.deletedCount == 1)
        #expect(menu.inRecentlyDeleted)
        #expect(menu.deleteTitle == "Recover")
        #expect(menu.deleteEnabled)
        #expect(menu.deleteImmediatelyEnabled)
        #expect(menu.emptyEnabled)
        #expect(!menu.taskItemsEnabled)
        #expect(!menu.openEnabled)
        #expect(!menu.rescheduleEnabled)
    }
}

@Suite struct RecentlyDeletedMenuTests {
    @Test func everythingIsOffUnderASheet() {
        let m = MenuState(selected: 1, editing: true, hasOverdue: true, view: .deleted, hasLink: true, deletedCount: 2,
                          confirming: true)
        #expect(!m.taskItemsEnabled && !m.deleteEnabled && !m.deleteImmediatelyEnabled && !m.emptyEnabled)
        #expect(!m.rescheduleEnabled && !m.openLinkEnabled && !m.closeEnabled && !m.searchEnabled)
        #expect(!m.newTaskEnabled && !m.viewsEnabled)
        #expect(MenuState().newTaskEnabled && MenuState().viewsEnabled)
    }

    @Test func emptyNeedsSomethingToEmpty() {
        #expect(!MenuState().emptyEnabled)
        #expect(MenuState(view: .inbox, deletedCount: 2).emptyEnabled)
        #expect(!MenuState(view: .inbox, popover: true, deletedCount: 2).emptyEnabled)
    }

    @Test func deleteImmediatelyOnlyInRecentlyDeleted() {
        #expect(!MenuState(selected: 1, view: .inbox).deleteImmediatelyEnabled)
        #expect(MenuState(selected: 1, view: .deleted).deleteImmediatelyEnabled)
        #expect(!MenuState(selected: 0, view: .deleted).deleteImmediatelyEnabled)
        #expect(MenuState(view: .inbox).deleteTitle == "Delete")
    }
}
