import Foundation

/// Where a dragged row lands (user report 2026-12-15: the sidebar's Anytime
/// did not light up; each sidebar row is its own drop target, its whole row).
public enum DropRules {
    /// The sidebar rows that take dropped rows: the Inbox and Anytime
    /// (`ListState.move(_:to:)`); nothing else lights up.
    public static func takesDrops(_ kind: ViewKind) -> Bool { kind == .inbox || kind == .anytime }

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

    /// A press over a row becomes a drag once the pointer has moved this far,
    /// in any direction (up and down too); less is a click.
    public static let dragThreshold = 4.0
    public static func isDrag(dx: Double, dy: Double) -> Bool { (dx * dx + dy * dy).squareRoot() >= dragThreshold }

    /// Where the drag card sits (y up, AppKit's terms): its leading edge 24 pt
    /// left of the grab point, its middle at the pointer, so the pointer is on it.
    public static func cardOrigin(grab: (x: Double, y: Double), height: Double) -> (x: Double, y: Double) {
        (grab.x - 24, grab.y - height / 2)
    }
}
