import Foundation

/// The debug-only `--drive <script>` mode: one step per line.
///
///     # comment
///     seed                 insert the sample tasks
///     key cmd+n            one key press; modifiers cmd, shift, opt, ctrl
///     type Buy milk        types each character as a key press
///     wait 0.5             seconds
///     shot path.png        screenshot of the main window
///     menu                 print the main menu: titles, shortcuts, enabled
public enum DriveStep: Equatable, Sendable {
    case seed
    case key(KeyPress)
    case type(String)
    case wait(Double)
    case shot(String)
    case menu

    public struct KeyPress: Equatable, Sendable {
        public enum Modifier: String, CaseIterable, Sendable { case cmd, shift, opt, ctrl }
        public var modifiers: Set<Modifier>
        /// A named key (`DriveStep.namedKeys`) or a single character.
        public var key: String

        public init(modifiers: Set<Modifier>, key: String) {
            self.modifiers = modifiers
            self.key = key
        }
    }

    public static let namedKeys: Set<String> = ["return", "esc", "space", "delete", "tab", "up", "down", "left", "right"]

    public struct ParseError: Error, Equatable, CustomStringConvertible {
        public let line: Int
        public let text: String
        public var description: String { "line \(line): cannot read \"\(text)\"" }
    }

    public static func parse(_ script: String) throws -> [DriveStep] {
        var steps: [DriveStep] = []
        for (n, raw) in script.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let word = line.prefix { $0 != " " }
            let rest = line.dropFirst(word.count).trimmingCharacters(in: .whitespaces)
            let fail = ParseError(line: n + 1, text: line)
            switch (word, rest.isEmpty) {
            case ("seed", true): steps.append(.seed)
            case ("menu", true): steps.append(.menu)
            case ("type", false): steps.append(.type(String(raw.trimmingCharacters(in: .whitespaces).dropFirst(5))))
            case ("shot", false): steps.append(.shot(rest))
            case ("wait", false):
                guard let s = Double(rest), s >= 0 else { throw fail }
                steps.append(.wait(s))
            case ("key", false):
                guard let press = keyPress(rest) else { throw fail }
                steps.append(.key(press))
            default: throw fail
            }
        }
        return steps
    }

    /// `cmd+shift+z` → modifiers {cmd, shift}, key "z". Keys are lowercased.
    static func keyPress(_ spec: String) -> KeyPress? {
        var parts = spec.lowercased().split(separator: "+").map(String.init)
        guard let key = parts.popLast(), key.count == 1 || namedKeys.contains(key) else { return nil }
        var mods: Set<KeyPress.Modifier> = []
        for p in parts {
            guard let m = KeyPress.Modifier(rawValue: p) else { return nil }
            mods.insert(m)
        }
        return KeyPress(modifiers: mods, key: key)
    }
}
