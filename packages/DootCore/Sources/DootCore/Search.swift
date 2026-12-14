import Foundation

/// One global search (PLAN 8.2.1, RESEARCH Part 4): every word typed must be
/// in the title, the link or the note, ignoring case and accents, anywhere
/// in a word. No dates, operators or scopes.
public enum Search {
    private static let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]

    /// The words of a query, folded (case and accents removed) once here
    /// rather than for every task. Empty means search is off.
    public static func words(_ query: String) -> [String] {
        query.split(whereSeparator: \.isWhitespace).map { fold(String($0)) }
    }

    /// Every word (from `words`, so folded) is in the title, the link (the
    /// whole URL) or the note.
    // ponytail: linear scan of every task per keystroke; a #Predicate with
    // localizedStandardContains (SwiftData pushes it to SQLite) if a store
    // ever makes typing lag. 10,000 tasks are timed in SearchTests.
    public static func matches(_ words: [String], title: String, link: URL?, note: String) -> Bool {
        guard !words.isEmpty else { return false }
        // One folded haystack: a word has no whitespace, so it never spans the joins.
        let text = fold("\(title)\n\(link?.absoluteString ?? "")\n\(note)")
        return words.allSatisfy { text.contains($0) }
    }

    /// Case and accents removed, as the match ignores them. Not the user's
    /// locale: the tests pin theirs.
    static func fold(_ s: String) -> String { s.folding(options: options, locale: nil) }

    /// The parts of a title or host label to draw semibold: every place each
    /// word is found, so what is highlighted is what matched.
    public static func ranges(of words: [String], in text: String) -> [Range<String.Index>] {
        var out: [Range<String.Index>] = []
        for w in words where !w.isEmpty {
            var from = text.startIndex
            while from < text.endIndex, let r = text.range(of: w, options: options, range: from..<text.endIndex) {
                out.append(r)
                from = r.upperBound
            }
        }
        return out
    }

    /// The toolbar subtitle and the VoiceOver announcement: "4 results",
    /// "1 result", "No results".
    /// The field's placeholder and the title over the results. In Recently
    /// Deleted search finds only deleted tasks, and says so (review trash.md
    /// should-fix 2).
    public static func placeholder(in view: ViewKind) -> String {
        view == .deleted ? "Search Recently Deleted" : "Search all tasks"
    }

    public static func title(in view: ViewKind) -> String {
        view == .deleted ? "Search Recently Deleted" : "Search"
    }

    /// A search in Recently Deleted keeps its sidebar row selected; any other
    /// search belongs to no view (Part 4, 2).
    public static func keepsViewSelected(_ view: ViewKind) -> Bool { view == .deleted }

    public static func countText(_ n: Int) -> String {
        n == 0 ? "No results" : n == 1 ? "1 result" : "\(n) results"
    }
}

public extension ViewRules {
    /// Search results: the matched tasks once each. Live tasks first with no
    /// header, by due date (undated last); a task completed today stays
    /// there, struck through, by the same rule that keeps it in place in the
    /// views (`ListRules.isVisible`). Then "Done": earlier completions,
    /// newest first.
    static func searchSections(tasks: [TaskInfo], now: Date, calendar cal: Calendar) -> [ListSection] {
        var live: [TaskInfo] = [], done: [TaskInfo] = []
        for t in tasks {
            if ListRules.isVisible(status: t.status, completedAt: t.completedAt, now: now, calendar: cal) { live.append(t) }
            else { done.append(t) }
        }
        live.sort { ListRules.precedes(due: $0.due, createdAt: $0.createdAt, sortIndex: $0.sortIndex,
                                       due: $1.due, createdAt: $1.createdAt, sortIndex: $1.sortIndex) }
        done.sort { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
        return [ListSection(kind: .plain, ids: live.map(\.id)), ListSection(kind: .done, ids: done.map(\.id))]
            .filter { !$0.ids.isEmpty }
    }
}

/// The toolbar's search item in a narrow window: NSSearchToolbarItem's
/// behaviour, which SwiftUI does not offer on macOS (`.searchable` lost ↓
/// and Esc, DECISIONS M6). Below `collapseBelow` points of list width the
/// field is a magnifying-glass button; ⌘F or a click expands it, and it
/// collapses again once it loses focus with nothing typed.
public enum SearchToolbar {
    /// The list (detail column) width the field and + still fit beside the title.
    public static let collapseBelow: Double = 520
    /// The field's width: full when there is room, narrower when expanded in a narrow window.
    public static let wideField: Double = 220
    public static let narrowField: Double = 150

    /// `active`: ⌘F or the button expanded it, until the field loses focus.
    public static func showsField(listWidth: Double, query: String, active: Bool) -> Bool {
        listWidth >= collapseBelow || active || !Search.words(query).isEmpty
    }

    public static func fieldWidth(listWidth: Double) -> Double {
        listWidth >= collapseBelow ? wideField : narrowField
    }
}
