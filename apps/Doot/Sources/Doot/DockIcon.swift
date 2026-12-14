import AppKit
import DootCore
import Observation
import SwiftUI

/// The count on the Dock icon: Today's sidebar count (`DockBadge`, user
/// decision 2026-12-15). `NSDockTile.badgeLabel` is plain AppKit: no
/// notification permission. Redrawn when the main window's model changes
/// (its `ListState`: the day, a task kept in place), after each of its saves
/// (`ListModel.save`, which every task change goes through, the capture
/// panel's too), and when the switch flips.
enum DockIcon {
    /// Settings' "Show count on Dock icon"; on unless switched off.
    static var enabled: Bool {
        UserDefaults.standard.object(forKey: Prefs.showDockBadge) as? Bool ?? true
    }

    /// The model the badge follows, `ListModel.main` once started. Snapshot
    /// and test models never touch the badge.
    private static weak var model: ListModel?

    static func start(_ model: ListModel) {
        self.model = model
        update()
        track(model)
    }

    /// Any change to the model's state redraws the badge, as it redraws the
    /// sidebar's Today count.
    private static func track(_ model: ListModel) {
        withObservationTracking { _ = model.state } onChange: {
            DispatchQueue.main.async {
                update()
                track(model)
            }
        }
    }

    /// After a save: only the followed model's.
    static func saved(_ model: ListModel) {
        if model === self.model { update() }
    }

    static func update() {
        guard let model else { return }
        let count = DockBadge.count(model.allItems().map(\.record), state: model.state)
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
