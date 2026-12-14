import Foundation

/// The number on Doot's Dock icon: Today's sidebar count, exactly (user
/// decision, 2026-12-15): due today, overdue, In progress whatever its date.
/// The same function the sidebar uses, so a new rule for Today is the
/// badge's too.
@MainActor public enum DockBadge {
    public static func count(_ tasks: [TaskRecord], state: ListState) -> Int {
        state.count(.today, tasks) ?? 0
    }

    /// The badge's text: none at 0 or with Settings' switch off.
    public static func label(count: Int, enabled: Bool) -> String? {
        enabled && count > 0 ? "\(count)" : nil
    }
}
