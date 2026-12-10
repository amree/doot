#if DEBUG
import AppKit
import DootCore
import SwiftData
import SwiftUI

/// The canvas's sample tasks (PLAN 9.2), shared by snapshots and drive.
enum SampleData {
    /// Monday weeks and English day names, as on the canvas, in the machine's zone.
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "en_GB")
        c.firstWeekday = 2
        return c
    }()

    /// "Today" in every canvas frame: Thursday 10 December 2026, 9:00.
    static let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 10, hour: 9))!

    private static func day(_ d: Int, _ m: Int = 12) -> CalendarDay {
        CalendarDay(year: m == 12 ? 2026 : 2027, month: m, day: d)
    }

    @discardableResult
    /// The canvas tasks, or `count` numbered undated ones ("Task 1" …) for
    /// long lists. The Inbox gets the same three tasks as in M1.
    static func seed(_ context: ModelContext, now: Date, count: Int? = nil) -> [TodoItem] {
        let done = { (d: Int) in calendar.date(byAdding: .hour, value: 8, to: day(d).start(in: calendar))! }
        let items = count.map { n in (1...n).map { TodoItem(title: "Task \($0)") } } ?? [
            TodoItem(title: "acme/api#42 Crash on launch", url: URL(string: "https://github.com/acme/api/issues/42")),
            TodoItem(title: "Slack message (acme)", url: URL(string: "https://acme.slack.com/archives/C024BE91L/p1765350000")),
            TodoItem(title: "Call the bank"),
            TodoItem(title: "Update résumé", status: .done, due: day(7), completedAt: done(7)),
            TodoItem(title: "Reply to landlord about renewal", due: day(8), url: URL(string: "message:%3C0A1B2C@mail.example.com%3E")),
            TodoItem(title: "Order new keyboard", status: .done, due: day(9), completedAt: done(9)),
            TodoItem(title: "ENG-482 Fix webhook retry", status: .inProgress, due: day(10), url: URL(string: "https://linear.app/acme/issue/ENG-482")),
            TodoItem(title: "Send November invoice", due: day(10)),
            TodoItem(title: "Review launch checklist", due: day(10), url: URL(string: "https://3.basecamp.com/123/buckets/456/todos/789")),
            TodoItem(title: "Book dentist", status: .done, due: day(10), completedAt: done(10)),
            TodoItem(title: "Draft Q1 plan", due: day(11)),
            TodoItem(title: "Renew car insurance", due: day(12)),
            TodoItem(title: "Follow up on API thread", due: day(14), url: URL(string: "https://acme.slack.com/archives/C024BE91L/p1765350001")),
            TodoItem(title: "Prepare demo for sprint review", due: day(16)),
            TodoItem(title: "Submit expense report", due: day(18)),
            TodoItem(title: "Plan year-end review", due: day(21)),
            TodoItem(title: "Back up laptop", due: day(31)),
            TodoItem(title: "Renew domain name", due: day(4, 1)),
            TodoItem(title: "File quarterly taxes", due: day(15, 1)),
            TodoItem(title: "Renew passport", due: day(2, 3)),
        ]
        return insert(items, context, now: now)
    }

    /// `seed demo`: the App Store screenshots' tasks, dated from `now` so the
    /// views look the same any day. Neutral and made up: no other company's
    /// name or host (PLAN 12), only doot.amree.dev and example.com links.
    @discardableResult
    static func seedDemo(_ context: ModelContext, now: Date) -> [TodoItem] {
        let today = CalendarDay(now, calendar: calendar)
        let on = { (n: Int) in CalendarDay(calendar.date(byAdding: .day, value: n, to: today.start(in: calendar))!, calendar: calendar) }
        let done = { (n: Int) in calendar.date(byAdding: .hour, value: 8, to: on(n).start(in: calendar))! }
        let items = [
            // Inbox
            TodoItem(title: "Read the Doot getting started guide", url: URL(string: "https://doot.amree.dev/support")),
            TodoItem(title: "Look into a standing desk", url: URL(string: "https://shop.example.com/desks/standing")),
            TodoItem(title: "Call the bank about the new card"),
            TodoItem(title: "Pick a birthday present for Mum"),
            TodoItem(title: "Clear out the spare room"),
            // Today: late, started, due
            TodoItem(title: "Reply to the landlord about renewal", due: on(-2)),
            TodoItem(title: "Return the library books", due: on(-1)),
            TodoItem(title: "Write the quarterly report", status: .inProgress, due: on(0),
                     note: "Sections 1 to 3 are done. Waiting on the sales numbers from Priya."),
            TodoItem(title: "Send the November invoice", due: on(0)),
            TodoItem(title: "Review the launch checklist", due: on(0), url: URL(string: "https://intranet.example.com/launch/checklist")),
            TodoItem(title: "Book a dentist appointment", due: on(0)),
            // Upcoming
            TodoItem(title: "Draft the team offsite agenda", due: on(1)),
            TodoItem(title: "Renew car insurance", due: on(2)),
            TodoItem(title: "Prepare slides for the Monday meeting", due: on(4)),
            TodoItem(title: "Submit expense report", due: on(6)),
            TodoItem(title: "Plan the year-end review", due: on(11)),
            TodoItem(title: "Back up the laptop", due: on(21)),
            TodoItem(title: "File quarterly taxes", due: on(36)),
            TodoItem(title: "Renew passport", due: on(82)),
            // Done
            TodoItem(title: "Update résumé", status: .done, due: on(-3), completedAt: done(-3)),
            TodoItem(title: "Order a new keyboard", status: .done, due: on(-1), completedAt: done(-1)),
            TodoItem(title: "Pay the electricity bill", status: .done, due: on(0), completedAt: done(0)),
            TodoItem(title: "Renew the gym membership", status: .done, due: on(-2), completedAt: done(-2)),
        ]
        return insert(items, context, now: now)
    }

    private static func insert(_ items: [TodoItem], _ context: ModelContext, now: Date) -> [TodoItem] {
        for (i, item) in items.enumerated() {
            item.createdAt = now.addingTimeInterval(Double(i - items.count) * 60)
            context.insert(item)
        }
        try? context.save()
        return items
    }
}

/// `make snapshots`: renders each screen offscreen, light and dark, to PNGs,
/// from seeded sample data in an in-memory store. Debug builds only.
/// Offscreen, the window is never key: selection draws grey, the glass
/// sidebar comes out blank, and an open title field looks like plain text.
/// `make drive` screenshots of the real window cover those.
/// Copied from WorkedEnough's `Snapshots.swift`.
enum Snapshots {
    static func run(to dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        // Each canvas frame: the view, then any changes on top of the seed.
        let find = { (items: [TodoItem], title: String) in items.first { $0.title == title }! }
        let shots: [(String, seed: Bool, (ListModel, [TodoItem]) -> Void)] = [
            ("01-today", true, { m, _ in m.selection = [] }),
            // Canvas "Proposal (Q19): Today, one home per task": two more started.
            ("02-today-one-home", true, { m, items in
                m.setStatus(.inProgress, [find(items, "Prepare demo for sprint review").id, find(items, "Call the bank").id])
                m.selection = []
            }),
            ("03-upcoming", true, { m, _ in m.show(.upcoming); m.selection = [] }),
            // Canvas "Proposal (Q19): Upcoming, one list" is drawn after the two starts.
            ("04-upcoming-one-home", true, { m, items in
                m.setStatus(.inProgress, [find(items, "Prepare demo for sprint review").id, find(items, "Call the bank").id])
                m.show(.upcoming)
                m.selection = []
            }),
            ("06-inbox", true, { m, _ in m.show(.inbox); m.selection = [] }),
            ("07-done", true, { m, _ in m.show(.done); m.selection = [] }),
            ("08-today-empty", false, { _, _ in }),
            ("09-card", true, { m, items in m.openTask(find(items, "Review launch checklist").id) }),
            ("10-inbox-selected-done", true, { m, items in
                m.show(.inbox)
                m.selection = [find(items, "Call the bank").id]
                m.toggleDone()
            }),
            // M6: canvas "Search: results", "Search: no results", "Task open, with a note".
            ("11-search", true, { m, _ in m.query = "renew"; m.selection = [] }),
            ("12-search-none", true, { m, _ in m.query = "dentsit" }),
            ("13-card-note", true, { m, items in
                let task = find(items, "Review launch checklist")
                task.note = "Pricing page copy is still the old one. Check with Sam first.\nRollback steps are in the last comment."
                m.openTask(task.id)
            }),
            // The empty state of each view (PLAN 9.2, frame 8; canvas "Empty Today").
            ("14-inbox-empty", false, { m, _ in m.show(.inbox) }),
            ("15-upcoming-empty", false, { m, _ in m.show(.upcoming) }),
            ("16-done-empty", false, { m, _ in m.show(.done) }),
            // Recently Deleted: days left from 30 down, last deleted first.
            ("17-recently-deleted", true, { m, items in
                for (title, daysAgo) in [("Call the bank", 0), ("Order new keyboard", 1), ("Renew passport", 12),
                                         ("Slack message (acme)", 28)] {
                    find(items, title).deletedAt = SampleData.calendar.date(byAdding: .day, value: -daysAgo, to: SampleData.today)
                }
                m.show(.deleted)
            }),
            ("18-recently-deleted-empty", false, { m, _ in m.show(.deleted) }),
        ]
        for (appearance, name) in [(NSAppearance.Name.aqua, "light"), (.darkAqua, "dark")] {
            for (shot, seed, configure) in shots {
                let container = try! Store.make(.memory)
                let model = ListModel(context: container.mainContext)
                model.now = { SampleData.today }
                model.calendar = SampleData.calendar
                model.dayChanged()
                let items = seed ? SampleData.seed(container.mainContext, now: SampleData.today) : []
                configure(model, items)
                render(
                    MainView(model: model).modelContainer(container), appearance: appearance,
                    to: dir.appending(path: "\(shot)-\(name).png"))
            }
        }
        print("Snapshots written to \(dir.path)")
    }

    /// A titled window, so the sidebar and toolbar draw as they do on screen.
    private static func render(_ view: some View, appearance: NSAppearance.Name, to url: URL) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance)
        window.contentViewController = NSHostingController(rootView: view)
        window.setContentSize(NSSize(width: 1100, height: 700))
        window.alphaValue = 0.01
        window.orderFrontRegardless()
        // Let SwiftUI lay out, then let List populate its rows.
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        if let frame = window.contentView?.superview, let rep = frame.bitmapImageRepForCachingDisplay(in: frame.bounds) {
            frame.cacheDisplay(in: frame.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: url)
        }
        window.orderOut(nil)
    }
}
#endif
