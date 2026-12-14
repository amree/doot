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
            ("T  ⌘T", "Plan for today, or take it off Today"),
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

