import Foundation

/// The capture panel's rules (PLAN 7, 8.3).
public enum CaptureRules {
    /// The title a capture saves: every run of whitespace (a pasted line
    /// break, a tab) becomes one space, and the ends are trimmed. `nil` when
    /// nothing is left, so a blank Return saves nothing.
    public static func title(_ text: String) -> String? {
        let words = text.split(whereSeparator: { $0.isWhitespace || $0.isNewline })
        return words.isEmpty ? nil : words.joined(separator: " ")
    }
}
