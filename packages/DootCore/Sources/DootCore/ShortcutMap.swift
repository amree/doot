import Foundation

/// The keyboard shortcuts window (Help > Keyboard Shortcuts, ⌘/): the whole
/// map of RESEARCH Part 2, 2 with Parts 4 and 5's additions, by where the
/// keys work.
public enum ShortcutMap {
    public struct Item: Hashable, Sendable {
        public let keys: String
        public let action: String
    }

    public struct Group: Hashable, Sendable {
        public let title: String
        public let items: [Item]
    }

    private static func g(_ title: String, _ items: [(String, String)]) -> Group {
        Group(title: title, items: items.map { Item(keys: $0.0, action: $0.1) })
    }

    /// The map, with the capture hotkey as it is set now (RESEARCH Part 2,
    /// 5; review M6 should-fix 2), or a line saying it is off.
    public static func groups(capture: String?) -> [Group] {
        [g("Anywhere", [capture.map { ($0, "Open or close the capture panel (Settings changes it)") }
            ?? ("None", "The capture shortcut is off: set one in Settings")])] + rest
    }

    private static let rest: [Group] = [
        g("Main window", [
            ("⌘N  C", "New task"),
            ("⌘F  ⌘K  /", "Search all tasks"),
            ("⌘1 – ⌘7", "Inbox, Today, Upcoming, Anytime, Done, All, Recently Deleted"),
            ("G I  G E  G X", "Go to Inbox, All, Recently Deleted"),
            ("⌘}  ⌘{", "Next and previous view"),
            ("⌘0", "Show the main window"),
            ("⌃⌘S", "Hide or show the sidebar"),
            ("Tab  ⇧Tab", "Between the sidebar and the list"),
            ("⌘,", "Settings"),
            ("⌘/  ?", "This window"),
            ("⌘Z  ⇧⌘Z", "Undo and redo"),
        ]),
        g("Tasks", [
            ("↑ ↓  J K", "Move the selection"),
            ("⇧↑ ⇧↓  ⌘A", "Extend the selection, select all"),
            ("⌥⌘↑  ⌥⌘↓", "Move up or down by hand (or drag), among the same day's tasks"),
            ("Return", "Open the task as a card"),
            ("Space  ⌥⌘3", "Done or not done"),
            ("⌥⌘2", "In progress or not"),
            ("⌥⌘1", "Mark as Todo"),
            ("S  ⇧⌘S", "Status…"),
            ("D  ⇧D  ⌘D", "Set date…"),
            ("T  ⌘T", "Due today"),
            ("⇧⌘T", "Due tomorrow"),
            ("⇧⌘D", "Clear date (to Anytime)"),
            ("⇧⌘M", "Move to Anytime, or back to the Inbox"),
            ("⇧⌘R", "Reschedule overdue to today"),
            ("O  ⌘O", "Open the link"),
            ("⌘L  ⌃L", "Add or edit the link…"),
            ("⌘C", "Copy the title, and the link below it"),
            ("⌥⌘C", "Copy the link"),
            ("⌫  ⌘⌫", "Delete (to Recently Deleted)"),
        ]),
        g("Recently Deleted", [
            ("⌘⌫  #", "Recover"),
            ("⌫  ⌥⌘⌫", "Delete immediately…"),
            ("⇧⌘⌫", "Empty Recently Deleted… (from any view)"),
        ]),
        g("Search", [
            ("↓  Return", "From the field into the results"),
            ("Esc", "Leave the search, back to the view"),
        ]),
        g("A task open as a card", [
            ("Tab ↓  ⇧Tab ↑", "Between the title and the note (↑ from the note's first line)"),
            ("Return", "Close (in the title); a new line in the note"),
            ("⌘↩", "Close and keep the changes"),
            ("⌘⌫", "Delete to the start of the line"),
            ("Esc", "Close and revert"),
        ]),
        g("Capture panel and new task", [
            ("Return  ⌘↩", "Save"),
            ("⇧Return  ⇧⌘↩", "Save and add another"),
            ("Tab ↓  ⇧Tab ↑", "Between the title and the note (↑ from the note's first line)"),
            ("⌘V", "Paste: a link fills the link pill"),
            ("⌃L", "The link pill's popover"),
            ("⌫ at the start", "Remove the link, then the date"),
            ("Esc", "Discard"),
        ]),
        g("Status popover", [
            ("1 2 3", "Todo, In progress, Done"),
            ("↓ ↑  Return", "Move, then pick"),
            ("Esc", "Close without a change"),
        ]),
        g("Link popover", [
            ("Return", "Save the link (an emptied field removes it)"),
            ("Esc", "Close without a change"),
        ]),
        g("Date popover", [
            ("Return", "Set the typed date"),
            ("↓ ↑", "Presets, then the calendar"),
            ("Esc", "Close without a change"),
        ]),
    ]
}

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
        case dueToday = "Due today"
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
            : [.markTodo, .markInProgress, .toggleDone, .setDate, .editLink, .move, .openLink, .delete]
    }

    /// Every chord of a command, as the table lists them ("D", "⇧D", "⌘D").
    static func keys(_ command: Command) -> [String] {
        let item = groups(capture: nil).flatMap(\.items).first { $0.action == command.rawValue }
        return item.map { $0.keys.components(separatedBy: "  ").filter { !$0.isEmpty } } ?? []
    }

    /// The one key a menu item shows: the first the table lists.
    static func primary(_ command: Command) -> String? { keys(command).first }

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
