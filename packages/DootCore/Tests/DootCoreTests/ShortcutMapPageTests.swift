import Foundation
import Testing
@testable import DootCore

/// web/shortcuts.html is generated from ShortcutMap by scripts/shortcuts-page.py.
/// This reads the page back and compares it with the map itself, so it fails
/// when the page is stale or the script misreads a change to the map.
@Suite struct ShortcutMapPageTests {
    struct Row: Equatable, CustomStringConvertible {
        let group: String, keys: [String], action: String
        var description: String { "\(group): \(keys.joined(separator: " ")) = \(action)" }
    }

    static let page = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "../../web/shortcuts.html").standardizedFileURL

    static func unescape(_ s: Substring) -> String {
        String(s).replacing("&lt;", with: "<").replacing("&gt;", with: ">").replacing("&amp;", with: "&")
    }

    func pageRows() throws -> [Row] {
        let html = try String(contentsOf: Self.page, encoding: .utf8)
        var rows: [Row] = []
        var group = ""
        for line in html.split(separator: "\n") {
            if let m = line.firstMatch(of: /<h2 id="[^"]*">(.*)<\/h2>/) {
                group = Self.unescape(m.1)
            } else if line.hasPrefix("<tr>"), let th = line.firstMatch(of: /<th scope="row">(.*)<\/th>/) {
                let keys = line.matches(of: /<kbd>(.*?)<\/kbd>/).map { Self.unescape($0.1) }
                rows.append(Row(group: group, keys: keys, action: Self.unescape(th.1)))
            }
        }
        return rows
    }

    func mapRows() -> [Row] {
        ShortcutMap.groups(capture: "⌥Space").flatMap { g in
            g.items.map { item in
                // Words in lowercase and the dash are text beside the keys ("⌫ at the start").
                let keys = item.keys.split(separator: " ").map(String.init)
                    .filter { $0 != "–" && !$0.allSatisfy(\.isLowercase) }
                return Row(group: g.title, keys: keys,
                           action: item.action == "This window" ? "The shortcuts window" : item.action)
            }
        }
    }

    @Test func pageMatchesMap() throws {
        let page = try pageRows()
        let map = mapRows()
        #expect(!page.isEmpty, "no rows found in \(Self.page.path)")
        #expect(page == map, "web/shortcuts.html is stale: run python3 scripts/shortcuts-page.py")
    }
}
