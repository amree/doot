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

    /// Sort order: by due date with undated tasks last, then oldest first,
    /// so a new task lands at the bottom beside "+ New task".
    public static func precedes(due a: Date?, createdAt ca: Date, due b: Date?, createdAt cb: Date) -> Bool {
        switch (a, b) {
        case let (a?, b?) where a != b: return a < b
        case (.some, .none): return true
        case (.none, .some): return false
        default: return ca < cb
        }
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

    /// The grey label beside a linked task: the host without "www.".
    public static func hostLabel(_ url: URL?) -> String? {
        guard let host = url?.host(), !host.isEmpty else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    /// The link chip on an open card: host and path, with the middle of a
    /// long path elided ("3.basecamp.com/…/todos/789").
    public static func linkChipLabel(_ url: URL?) -> String? {
        guard let url else { return nil }
        guard let host = hostLabel(url) else { return url.absoluteString }
        let parts = url.path().split(separator: "/").map(String.init)
        if parts.count <= 2 { return ([host] + parts).joined(separator: "/") }
        return "\(host)/…/\(parts.suffix(2).joined(separator: "/"))"
    }
}
