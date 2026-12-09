#if DEBUG
import AppKit
import DootCore
import SwiftData
import SwiftUI

/// The canvas's sample tasks (PLAN 9.2, frame 6), shared by snapshots and drive.
enum SampleData {
    /// "Today" in every canvas frame: Thursday 10 December 2026, 9:00.
    static let today = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 10, hour: 9))!

    @discardableResult
    /// The canvas tasks, or `count` numbered ones ("Task 1" …) for long lists.
    static func seed(_ context: ModelContext, now: Date, count: Int? = nil) -> [TodoItem] {
        let items = count.map { n in (1...n).map { TodoItem(title: "Task \($0)") } } ?? [
            TodoItem(title: "acme/api#42 Crash on launch", url: URL(string: "https://github.com/acme/api/issues/42")),
            TodoItem(title: "Slack message (acme)", url: URL(string: "https://acme.slack.com/archives/C024BE91L/p1765350000")),
            TodoItem(title: "Call the bank"),
        ]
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
        let shots: [(String, seed: Bool, (ListModel, [TodoItem]) -> Void)] = [
            ("01-inbox", true, { model, _ in model.selection = [] }),
            ("02-inbox-selected-done", true, { model, items in
                model.selection = [items[2].id]
                model.toggleDone()
            }),
            ("03-inbox-empty", false, { _, _ in }),
        ]
        for (appearance, name) in [(NSAppearance.Name.aqua, "light"), (.darkAqua, "dark")] {
            for (shot, seed, configure) in shots {
                let container = try! Store.make(.memory)
                let model = ListModel(context: container.mainContext)
                model.now = { SampleData.today }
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
