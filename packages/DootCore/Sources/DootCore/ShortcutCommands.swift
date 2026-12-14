import Foundation

/// The keys of the commands shown elsewhere (context menus, tooltips),
/// read from `ShortcutMap`'s table, so the menus, the context menus, the
/// ⌘/ window and web/shortcuts.html never disagree (user request
/// 2026-12-15). Each raw value is the row's action text.
public extension ShortcutMap {
    enum Command: String, CaseIterable, Sendable {
        case newTask = "New task"
        case search = "Search all tasks"
        case toggleDone = "Done or not done"
        case markInProgress = "In progress or not"
        case markTodo = "Mark as Todo"
        case status = "Status…"
        case setDate = "Set date…"
        case planToday = "Plan for today, or take it off Today"
        case dueTomorrow = "Due tomorrow"
        case clearDate = "Clear date (to Anytime)"
        case move = "Move to Anytime, or back to the Inbox"
        case reschedule = "Reschedule overdue to today"
        case openLink = "Open the link"
        case editLink = "Add or edit the link…"
        case copy = "Copy the title, and the link below it"
        case copyLink = "Copy the link"
        case delete = "Delete (to Recently Deleted)"
        case recover = "Recover"
        case deleteImmediately = "Delete immediately…"
        case empty = "Empty Recently Deleted… (from any view)"
    }

    /// The commands a row's context menu offers, in a view or in Recently
    /// Deleted: each shows its primary key on the right.
    static func contextCommands(inRecentlyDeleted: Bool) -> [Command] {
        inRecentlyDeleted ? [.recover, .deleteImmediately]
            : [.markTodo, .markInProgress, .toggleDone, .setDate, .dueTomorrow, .planToday, .editLink, .move, .openLink, .delete]
    }

    /// Every chord of a command, as the table lists them ("D", "⇧D", "⌘D").
    static func keys(_ command: Command) -> [String] {
        let item = groups(capture: nil).flatMap(\.items).first { $0.action == command.rawValue }
        return item.map { $0.keys.components(separatedBy: "  ").filter { !$0.isEmpty } } ?? []
    }

    /// The one key a menu item shows: the first the table lists.
    static func primary(_ command: Command) -> String? { keys(command).first }

    /// The key a context-menu item shows (coordinator decision 2026-12-15):
    /// its first chord with ⌘, ⌥ or ⌃, the main menu's, never a bare list
    /// key (which must stay the focused list's only). Done shows ⌥⌘3.
    static func menuKey(_ command: Command) -> String? {
        keys(command).first { let c = Chord($0); return c.command || c.option || c.control }
    }

    /// A system help tag's text: "New task (⌘N, C)" (toolbar items keep the system's tag).
    static func helpText(_ text: String, _ command: Command) -> String {
        let k = keys(command)
        return k.isEmpty ? text : "\(text) (\(k.joined(separator: ", ")))"
    }

    /// Where a tooltip's keys must work: the list (every key), a card's or
    /// a draft's text field (only chords with Command, Option or Control: a
    /// bare letter types), the capture panel (only Control chords: it
    /// swallows Command keys).
    enum Place: Sendable { case list, field, panel }

    static func keys(_ command: Command, in place: Place) -> [String] {
        keys(command).filter { chord in
            let m = Chord(chord)
            switch place {
            case .list: return true
            case .field: return m.command || m.option || m.control
            case .panel: return m.control && !m.command
            }
        }
    }

    /// One chord taken apart, for a menu item's key equivalent.
    struct Chord: Equatable, Sendable {
        public var command = false, shift = false, option = false, control = false
        /// The key: a character ("d", "#"), or "space", "delete", "up", "down", "return".
        public var key: String

        public init(_ spec: String) {
            var rest = Substring(spec)
            while let c = rest.first, "⌃⌥⇧⌘".contains(c) {
                switch c {
                case "⌘": command = true
                case "⇧": shift = true
                case "⌥": option = true
                default: control = true
                }
                rest = rest.dropFirst()
            }
            let named = ["Space": "space", "⌫": "delete", "↑": "up", "↓": "down", "↩": "return", "Return": "return"]
            if let n = named[String(rest)] {
                key = n
            } else if rest.count == 1, let c = rest.first, c.isLetter, c.isUppercase {
                // A bare capital is the plain key ("D"); with ⇧ it is ⇧D.
                key = String(c).lowercased()
            } else {
                key = String(rest)
            }
        }
    }
}
