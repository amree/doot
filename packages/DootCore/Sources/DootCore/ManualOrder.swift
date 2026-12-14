import Foundation

/// Manual order (user decision 2026-12-14, Things-style): a moved task gets
/// a key between its new neighbours', so one move writes only the moved
/// rows. Keys share the space of `ListRules.orderKey` (creation time in
/// seconds for a task never moved). When a gap gets too small, the group is
/// numbered again from its first key.
public enum ManualOrder {
    /// The smallest step between two keys before the group is renumbered.
    /// Keys are about 8e8 (seconds), where a Double still resolves ~1e-7.
    public static let minimumStep = 1e-5
    /// The step for keys put at an end of a group, or renumbered: small, so
    /// a moved row's key stays below a task created a moment later (which
    /// must land after it, last), but far above `minimumStep`.
    public static let endStep = 1e-3

    /// Keys for `count` tasks put after `lower` and before `upper` (nil: an
    /// end of the group), in order; nil when they no longer fit.
    public static func keys(count: Int, after lower: Double?, before upper: Double?) -> [Double]? {
        guard count > 0 else { return [] }
        switch (lower, upper) {
        case (nil, nil): return (0..<count).map { Double($0) * endStep }
        case (let l?, nil): return (1...count).map { l + Double($0) * endStep }
        case (nil, let u?): return (1...count).map { u - Double(count + 1 - $0) * endStep }
        case (let l?, let u?):
            let step = (u - l) / Double(count + 1)
            guard step >= minimumStep else { return nil }
            return (1...count).map { l + step * Double($0) }
        }
    }

    /// A whole group renumbered in its new order, `endStep` apart, from `base`.
    public static func renumbered(_ count: Int, from base: Double) -> [Double] {
        (0..<count).map { base + Double($0) * endStep }
    }
}
