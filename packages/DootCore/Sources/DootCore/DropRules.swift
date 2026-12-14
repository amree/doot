import Foundation

/// Where a dragged row lands (user report 2026-12-15: the sidebar's Anytime
/// often did not light up with the cursor in the middle of its row; the
/// drop region was the label, not the row).
public enum DropRules {
    /// The sidebar row under the cursor: the nearest row centre within half
    /// the row pitch (the smallest spacing of neighbouring centres, so the
    /// gap between groups belongs to no row), if that row takes drops. On a
    /// row edge the row below wins.
    public static func sidebarTarget(y: Double, rows: [(kind: ViewKind, centerY: Double)],
                                     accepting: Set<ViewKind> = [.inbox, .anytime]) -> ViewKind? {
        let centres = rows.map(\.centerY).sorted()
        let pitch = zip(centres, centres.dropFirst()).map { $1 - $0 }.filter { $0 > 0 }.min() ?? 28
        let reach = pitch / 2
        let near = rows.filter { abs($0.centerY - y) <= reach }
        guard let row = near.min(by: { a, b in
            let (da, db) = (abs(a.centerY - y), abs(b.centerY - y))
            return da != db ? da < db : a.centerY > b.centerY
        }), accepting.contains(row.kind) else { return nil }
        return row.kind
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
