import AppKit
import DootCore
import SwiftUI

/// The count on the Dock icon (`DockBadge`: open tasks due today or
/// overdue). `NSDockTile.badgeLabel` is plain AppKit: no notification
/// permission (DECISIONS 2026-12-15). Set at launch, after every save
/// (`ListModel.save`, which every change to a task goes through, the
/// capture panel's too), at the day change, and when the switch flips.
enum DockIcon {
    /// Settings' "Show count on Dock icon"; on unless switched off.
    static var enabled: Bool {
        UserDefaults.standard.object(forKey: Prefs.showDockBadge) as? Bool ?? true
    }

    private static var observers: [NSObjectProtocol] = []

    static func start() {
        update()
        // The same day-change notifications `ListModel` listens to.
        for name in [Notification.Name.NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange,
                     NSApplication.didBecomeActiveNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { update() }
            })
        }
    }

    /// Reads the clock itself (through the model's, so a pinned one holds):
    /// this may run before `ListModel` has seen the new day.
    static func update() {
        let model = ListModel.main
        let count = DockBadge.count(model.allItems().map(\.record), now: model.now(), calendar: model.calendar)
        NSApp.dockTile.badgeLabel = DockBadge.label(count: count, enabled: enabled)
    }

    /// The switch in Settings and the Doot menu: store, then redraw the badge.
    static func binding(_ raw: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { raw.wrappedValue }, set: {
            raw.wrappedValue = $0
            update()
        })
    }
}
