import Foundation
import Testing
@testable import DootCore

// Anytime and All (Doot 1.1, DECISIONS 2026-12-14): the Inbox holds tasks not
// yet sorted, Anytime the undated ones sorted out of it, All every open task.

@Suite struct AnytimeViewRulesTests {
    let cal = calendar()
    var now: Date { cal.at(2026, 12, 10, 9) }

    func task(_ due: Date? = nil, _ status: Status = .todo, leftInbox: Bool = false, completed: Date? = nil) -> TaskInfo {
        TaskInfo(id: UUID(), status: status, due: due, createdAt: now, completedAt: completed, leftInbox: leftInbox)
    }

    @Test func undatedHomeFollowsTheFlag() {
        #expect(ViewRules.home(task(), now: now, calendar: cal) == .inbox)
        #expect(ViewRules.home(task(leftInbox: true), now: now, calendar: cal) == .anytime)
        // A date or In progress still decides first.
        #expect(ViewRules.home(task(cal.at(2026, 12, 10), leftInbox: true), now: now, calendar: cal) == .today)
        #expect(ViewRules.home(task(cal.at(2026, 12, 20), leftInbox: true), now: now, calendar: cal) == .upcoming)
        #expect(ViewRules.home(task(nil, .inProgress, leftInbox: true), now: now, calendar: cal) == .today)
    }

    @Test func allHasEveryOpenTaskBySection() {
        let ip = task(nil, .inProgress), late = task(cal.at(2026, 12, 8)), due = task(cal.at(2026, 12, 10))
        let soon = task(cal.at(2026, 12, 11)), far = task(cal.at(2027, 3, 2)), sorted = task(leftInbox: true), inbox = task()
        let doneToday = task(nil, .done, leftInbox: true, completed: now)
        let doneBefore = task(nil, .done, completed: cal.at(2026, 12, 9))
        let deleted = TaskInfo(id: UUID(), status: .todo, due: nil, createdAt: now, completedAt: nil, deletedAt: now)
        let tasks = [inbox, sorted, far, soon, due, late, ip, doneToday, doneBefore, deleted]
        let s = ViewRules.sections(.all, tasks: tasks, now: now, calendar: cal)
        #expect(s.map(\.kind) == [.inProgress, .overdue, .today, .view(.upcoming), .view(.anytime), .view(.inbox)])
        // Upcoming is one section by date; a task done today stays in its place.
        #expect(s.map(\.ids) == [[ip.id], [late.id], [due.id], [soon.id, far.id], [sorted.id, doneToday.id], [inbox.id]])
        #expect(ViewRules.count(.all, tasks: tasks, now: now, calendar: cal) == 7)
        #expect(ViewRules.count(.anytime, tasks: tasks, now: now, calendar: cal) == 1)
        // Undo shows a task in its own home, never All.
        #expect(ViewRules.view(showing: [sorted.id], tasks: tasks, now: now, calendar: cal) == .anytime)
    }

    @Test func rowTextsInAll() {
        let fri = cal.at(2026, 12, 11)
        let text = { (section: ListSection.Kind, due: Date?) in
            DateRules.rowDueText(due, status: .todo, section: section, view: .all, now: now, calendar: cal)?.text
        }
        #expect(text(.view(.upcoming), fri) == "Fri")
        #expect(text(.today, cal.at(2026, 12, 10)) == nil)
        #expect(text(.overdue, cal.at(2026, 12, 8)) == "2d late")
        #expect(text(.view(.anytime), nil) == nil)
        let search = { (left: Bool) in
            DateRules.searchRowText(nil, status: .todo, completedAt: nil, section: .plain, leftInbox: left, now: now, calendar: cal)?.text
        }
        #expect(search(false) == "Inbox")
        #expect(search(true) == "Anytime")
    }

    @Test func menuTitles() {
        #expect(MenuState(view: .inbox, moveTo: .anytime).moveTitle == "Move to Anytime")
        #expect(MenuState(view: .anytime, moveTo: .inbox).moveTitle == "Move to Inbox")
        #expect(MenuState(view: .anytime).moveTitle == "Move to Inbox")
        #expect(!MenuState(view: .today).moveEnabled)
        #expect(MenuState(view: .inbox, moveTo: .anytime).moveEnabled)
        #expect(!MenuState(view: .inbox, popover: true, moveTo: .anytime).moveEnabled)
    }
}

@MainActor @Suite struct AnytimeListStateTests {
    @Test func moveToAnytimeLeavesTheInboxAtOnce() {
        var h = Harness()
        h.show(.inbox)
        h.select("Slack message (acme)")
        #expect(h.state.moveDestination(h.tasks) == .anytime)
        h.move()
        #expect(h.rows == ["acme/api#42 Crash on launch", "Call the bank"])
        #expect(h.selected == ["Call the bank"])
        #expect(h.rows(.anytime) == ["Slack message (acme)"])
        #expect(h.record("Slack message (acme)")?.leftInbox == true)
        #expect(h.allCounts == [2, 4, 10, 1, nil, 17, 0])
        #expect(h.undoName == "Undo Move to Anytime")
        h.undo()
        #expect(h.state.view == .inbox)
        #expect(h.record("Slack message (acme)")?.leftInbox == false)
        #expect(h.selected == ["Slack message (acme)"])
        h.redo()
        #expect(h.rows(.anytime) == ["Slack message (acme)"])
    }

    @Test func moveTakesTheWholeSelectionInOneStep() {
        var h = Harness()
        h.show(.inbox)
        h.selectAll()
        h.move()
        #expect(h.rows.isEmpty)
        #expect(h.rows(.anytime).count == 3)
        #expect(h.undos.count == 1)
        h.undo()
        #expect(h.rows.count == 3)
    }

    @Test func moveBackToTheInboxFromAnytime() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.move()
        h.show(.anytime)
        #expect(h.selected == ["Call the bank"])
        #expect(h.state.moveDestination(h.tasks) == .inbox)
        #expect(h.state.menuState(h.tasks).moveTitle == "Move to Inbox")
        h.move()
        #expect(h.rows.isEmpty)
        #expect(h.rows(.inbox).contains("Call the bank"))
        #expect(h.undoName == "Undo Move to Inbox")
    }

    @Test func moveIsOffWhereItMeansNothing() {
        var h = Harness()
        #expect(h.state.moveDestination(h.tasks) == nil)
        h.show(.upcoming)
        #expect(h.state.moveDestination(h.tasks) == nil)
        h.move()
        #expect(h.undos.isEmpty)
        h.show(.done)
        #expect(h.state.moveDestination(h.tasks) == nil)
        h.show(.inbox)
        h.run { $0.setQuery("bank", $1) }
        #expect(h.state.moveDestination(h.tasks) == nil)
    }

    @Test func moveInAllTogglesUndatedTasks() {
        var h = Harness()
        h.show(.all)
        h.select("Call the bank", "Send November invoice")
        // A dated task is not moved; the undated one is.
        #expect(h.state.moveDestination(h.tasks) == .anytime)
        h.move()
        #expect(h.record("Call the bank")?.leftInbox == true)
        #expect(h.due("Send November invoice") == "2026-12-10")
        // Still in All, in its new section.
        #expect(h.section(of: "Call the bank") == .view(.anytime))
        h.select("Call the bank")
        #expect(h.state.moveDestination(h.tasks) == .inbox)
        // Mixed: anything still in the Inbox wins, to Anytime.
        h.select("Call the bank", "Slack message (acme)")
        #expect(h.state.moveDestination(h.tasks) == .anytime)
        h.select("Send November invoice")
        #expect(h.state.moveDestination(h.tasks) == nil)
    }

    @Test func aDateSortsTheTaskSoClearingItGoesToAnytime() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.dueToday()
        #expect(h.record("Call the bank")?.leftInbox == true)
        h.show(.today)
        h.select("Call the bank")
        h.clearDate()
        #expect(h.rows(.anytime) == ["Call the bank"])
        // A task dated before 1.1 (flag never set) goes to Anytime too.
        h.select("Send November invoice")
        h.clearDate()
        #expect(h.rows(.anytime).contains("Send November invoice"))
        #expect(!h.rows(.inbox).contains("Send November invoice"))
        h.undo()
        #expect(h.record("Send November invoice")?.leftInbox == false)
        #expect(h.due("Send November invoice") == "2026-12-10")
    }

    @Test func newTaskDefaultsByView() {
        var h = Harness()
        h.show(.anytime)
        h.newTask()
        h.type("Read a book")
        h.returnKey()
        #expect(h.record("Read a book")?.leftInbox == true)
        #expect(h.rows == ["Read a book"])
        h.show(.inbox)
        h.newTask()
        h.type("Sort mail")
        h.returnKey()
        #expect(h.record("Sort mail")?.leftInbox == false)
        // A typed date sorts it.
        h.newTask()
        h.type("call bank fri")
        h.returnKey()
        #expect(h.record("call bank")?.leftInbox == true)
        // In All it goes to the Inbox, and the window stays in All.
        h.show(.all)
        h.newTask()
        #expect(h.state.view == .all)
        h.type("Water plants")
        h.returnKey()
        #expect(h.record("Water plants")?.leftInbox == false)
        #expect(h.section(of: "Water plants") == .view(.inbox))
        #expect(!h.state.isKeptInPlace(h.id("Water plants")))
        // Today: dated, so sorted.
        h.show(.today)
        h.newTask()
        h.type("Pay rent")
        h.returnKey()
        #expect(h.record("Pay rent")?.leftInbox == true)
    }

    @Test func captureIsSortedOnlyWithADate() {
        guard case .insert(let a) = ListState.capture("A", due: nil, now: .now),
              case .insert(let b) = ListState.capture("B", due: CalendarDay(year: 2026, month: 12, day: 11), now: .now)
        else { Issue.record(); return }
        #expect(!a.leftInbox)
        #expect(b.leftInbox)
    }

    @Test func recoverAndUndoKeepTheFlag() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.move()
        h.show(.anytime)
        h.delete()
        #expect(h.isDeleted("Call the bank"))
        h.undo()
        #expect(h.rows == ["Call the bank"])
        h.redo()
        h.show(.deleted)
        h.select("Call the bank")
        h.recover()
        #expect(h.record("Call the bank")?.leftInbox == true)
        #expect(h.rows(.anytime) == ["Call the bank"])
    }

    @Test func startedInAnytimeStaysInPlace() {
        var h = Harness()
        h.show(.inbox)
        h.select("Call the bank")
        h.move()
        h.show(.anytime)
        h.p()
        #expect(h.rows == ["Call the bank"])
        h.show(.today)
        #expect(h.rows.contains("Call the bank"))
    }

    @Test func doneInAllStaysInPlace() {
        var h = Harness()
        h.show(.all)
        h.select("Call the bank")
        h.space()
        #expect(h.statusOf("Call the bank") == .done)
        #expect(h.section(of: "Call the bank") == .view(.inbox))
        #expect(h.selected == ["Call the bank"])
        h.dayChanged(2026, 12, 11)
        #expect(!h.rows.contains("Call the bank"))
    }

    @Test func startedAndDoneTasksAreNotMoved() {
        var h = Harness()
        // ENG-482 is In progress (due today), Book dentist Done today.
        let ids: Set<UUID> = [h.id("ENG-482 Fix webhook retry"), h.id("Book dentist")]
        h.run { $0.move(ids, to: .anytime, $1) }
        #expect(h.last.changes.isEmpty)
        #expect(h.undos.isEmpty)
        #expect(h.due("ENG-482 Fix webhook retry") == "2026-12-10")
        // An undated task started in All: Move is off for it.
        h.show(.all)
        h.select("Call the bank")
        h.p()
        h.select("Call the bank")
        #expect(h.state.moveDestination(h.tasks) == nil)
    }

    @Test func aDragCarriesTheSelectionWhenItStartsInIt() {
        var h = Harness()
        h.select("Send November invoice", "Review launch checklist")
        #expect(h.state.dragged(h.id("Send November invoice")) == h.state.selection)
        #expect(h.state.dragged(h.id("Book dentist")) == [h.id("Book dentist")])
    }

    @Test func dropOnTheSidebarMovesAndClearsTheDate() {
        var h = Harness()
        let ids: Set<UUID> = [h.id("Send November invoice"), h.id("Call the bank")]
        h.select("Send November invoice")
        h.run { $0.move(ids, to: .anytime, $1) }
        #expect(h.due("Send November invoice") == nil)
        #expect(Set(h.rows(.anytime)) == ["Send November invoice", "Call the bank"])
        #expect(h.undos.count == 1)
        #expect(h.selected == ["Review launch checklist"])
        let bank = h.id("Call the bank")
        h.run { $0.move([bank], to: .inbox, $1) }
        #expect(h.rows(.inbox).contains("Call the bank"))
        // Only the Inbox and Anytime take a drop.
        h.run { $0.move(ids, to: .today, $1) }
        #expect(h.last.changes.isEmpty)
        h.undo()
        h.undo()
        #expect(h.due("Send November invoice") == "2026-12-10")
        #expect(h.record("Call the bank")?.leftInbox == false)
    }
}
