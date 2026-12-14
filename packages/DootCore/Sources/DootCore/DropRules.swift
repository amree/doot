import Foundation

/// Where a dragged row lands (user report 2026-12-15: the sidebar's Anytime
/// often did not light up with the cursor in the middle of its row; the
/// drop region was the label, not the row).
public enum DropRules {
    /// The sidebar row under the cursor: the nearest row centre within
    /// `reach` points (half a row and a little), if that row takes drops.
    public static func sidebarTarget(y: Double, rows: [(kind: ViewKind, centerY: Double)], reach: Double = 18,
                                     accepting: Set<ViewKind> = [.inbox, .anytime]) -> ViewKind? {
        guard let nearest = rows.min(by: { abs($0.centerY - y) < abs($1.centerY - y) }),
              abs(nearest.centerY - y) <= reach, accepting.contains(nearest.kind) else { return nil }
        return nearest.kind
    }

    /// A drop on a list row: before it in its upper half, after it in its lower half.
    public static func before(y: Double, height: Double) -> Bool { y < height / 2 }

    /// The move a drop on row `target` makes (`onMove`'s terms): the dragged
    /// rows' places in the section and the insertion point. nil when a
    /// dragged row is not in that section (a drop across sections).
    public static func move(dragged: [UUID], onto target: UUID, before: Bool, in section: [UUID]) -> (from: IndexSet, to: Int)? {
        guard let t = section.firstIndex(of: target), !dragged.isEmpty else { return nil }
        let from = dragged.map { section.firstIndex(of: $0) }
        guard from.allSatisfy({ $0 != nil }) else { return nil }
        return (IndexSet(from.compactMap { $0 }), before ? t : t + 1)
    }

    /// The drag preview's text: the first title, and "+N" for the rest.
    public static func previewBadge(count: Int) -> String? { count > 1 ? "+\(count - 1)" : nil }
}
