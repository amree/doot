import Foundation

/// Rules every task list shares: what shows, in what order, and where the
/// selection goes. Pure, so the app's list and its menu commands agree.
public enum ListRules {
    /// A Done task stays in place, dimmed, until the end of the day it was
    /// completed, then leaves the list (PLAN 3.4).
    public static func isVisible(status: Status, completedAt: Date?, now: Date, calendar: Calendar) -> Bool {
        guard status == .done else { return true }
        guard let completedAt else { return false }
        return calendar.isDate(completedAt, inSameDayAs: now)
    }

    /// Sort order: by due date with undated tasks last, then by the manual
    /// order (`orderKey`: the task's own place, else its creation time), so
    /// a new task lands at the bottom beside "+ New task".
    public static func precedes(due a: Date?, createdAt ca: Date, sortIndex ia: Double? = nil,
                                due b: Date?, createdAt cb: Date, sortIndex ib: Double? = nil) -> Bool {
        switch (a, b) {
        case let (a?, b?) where a != b: return a < b
        case (.some, .none): return true
        case (.none, .some): return false
        default:
            let (ka, kb) = (orderKey(sortIndex: ia, createdAt: ca), orderKey(sortIndex: ib, createdAt: cb))
            return ka != kb ? ka < kb : ca < cb
        }
    }

    /// A task's place among tasks with its due day (DECISIONS 2026-12-14,
    /// manual order): its `sortIndex` once it has been moved, else its
    /// creation time in seconds, so a store from before manual order keeps
    /// the order it had and a new task still lands last.
    public static func orderKey(sortIndex: Double?, createdAt: Date) -> Double {
        sortIndex ?? createdAt.timeIntervalSinceReferenceDate
    }

    /// Selection after `removed` rows leave `order`: the next remaining row
    /// after them, else the previous one, else nothing (RESEARCH Part 2, 3).
    public static func selection<ID: Hashable>(afterRemoving removed: Set<ID>, from order: [ID]) -> ID? {
        guard let last = order.lastIndex(where: removed.contains) else { return nil }
        if let next = order[(last + 1)...].first(where: { !removed.contains($0) }) { return next }
        return order[..<last].last(where: { !removed.contains($0) })
    }

    /// The list always has a selection when it has rows: keep the selected
    /// rows that are still there, else select the first row.
    public static func ensureSelection<ID: Hashable>(_ selection: Set<ID>, in order: [ID]) -> Set<ID> {
        let kept = selection.intersection(order)
        if !kept.isEmpty { return kept }
        return order.first.map { [$0] } ?? []
    }

    /// J / K: one row down (`by: 1`) or up (`by: -1`) from the selection,
    /// clamped to the ends. From several selected rows it moves from the
    /// lowest (down) or highest (up).
    public static func move<ID: Hashable>(_ selection: Set<ID>, in order: [ID], by delta: Int) -> ID? {
        guard !order.isEmpty else { return nil }
        let indices = order.indices.filter { selection.contains(order[$0]) }
        guard let from = delta > 0 ? indices.last : indices.first else { return order.first }
        return order[min(max(from + delta, 0), order.count - 1)]
    }

    /// The link chip: the host label (`LinkRules.hostLabel`, so it agrees
    /// with the row) and the path, with the middle of a long path elided
    /// ("basecamp.com/…/todos/789"). Mail and Slack app links show only
    /// their label.
    public static func linkChipLabel(_ url: URL?) -> String? {
        guard let url else { return nil }
        guard let host = LinkRules.hostLabel(url) else { return url.absoluteString }
        if ["message", "slack"].contains(url.scheme?.lowercased()) { return host }
        let parts = url.path().split(separator: "/").map(String.init)
        // A Linear issue by its ID, as the canvas draws it: "linear.app/…/ENG-482".
        if host == "linear.app", parts.count >= 3, parts[1] == "issue" { return "\(host)/…/\(parts[2])" }
        if parts.count <= 2 { return ([host] + parts).joined(separator: "/") }
        return "\(host)/…/\(parts.suffix(2).joined(separator: "/"))"
    }
}

/// When an open card closes because focus left it (clicking away keeps what
/// was typed). A click inside the card's own bounds is never leaving (user
/// report 2026-12-14: a click on the card's padding or a pill went to the
/// list, which took the keys, and the card closed): it puts the keys back in
/// the title instead. Nor does a popover of the card's.
public enum CardFocus {
    /// How long a press inside the card counts: the focus check runs 150 ms
    /// after the field lets go of the keys, so 0.3 s covers it, and a real
    /// click away a moment later still closes the card (review: 1 s kept the
    /// card open after a quick click on another row). Used once.
    public static let clickGrace: TimeInterval = 0.3

    public static func closes(cardHasKeys: Bool, popoverOpen: Bool, lastClickInside: Date?, now: Date) -> Bool {
        guard !cardHasKeys, !popoverOpen else { return false }
        if let click = lastClickInside, now.timeIntervalSince(click) <= clickGrace, now >= click { return false }
        return true
    }
}
