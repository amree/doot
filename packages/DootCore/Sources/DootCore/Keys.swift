import Foundation

/// The list's bare keys (RESEARCH Part 2, 3; Linear's, DECISIONS 2026-12-14):
/// handled on the list only, never while a card or a popover is open, never
/// with Command, Option or Control. They are not menu key equivalents, so a
/// text field always gets its letters, and the capture panel never sees them.
/// Matched on the character typed, so ⇧D is "D" and `?` and `#` work on any
/// layout that types them. G then I, E or X within a second goes to a view.
public struct ListKeys: Equatable, Sendable {
    public enum Command: Equatable, Sendable {
        case toggleDone, down, up, dueToday, datePopover, openLink, statusPopover, newTask, search, shortcuts, recover
        /// G then a letter: show this view.
        case show(ViewKind)
        /// G alone: waiting for the second key.
        case prefix
    }

    /// How long G waits for its second key.
    public static let prefixTimeout: TimeInterval = 1
    /// When G was pressed, while it waits.
    public private(set) var pendingG: Date?

    public init() {}

    /// One key press on the list. `characters` as typed (with Shift's
    /// effect); `shift` and `other` (Command, Option, Control) from the
    /// event. nil = leave it to the list (arrows, type-to-select).
    public mutating func press(_ characters: String, shift: Bool = false, other: Bool = false, editing: Bool,
                               popover: Bool, now: Date) -> Command? {
        let waiting = pendingG.map { now.timeIntervalSince($0) <= Self.prefixTimeout } ?? false
        pendingG = nil
        guard !editing, !popover, !other, characters.count == 1 else { return nil }
        if waiting, let view = Self.goTo[characters] { return .show(view) }
        // Any other key after G cancels it and does what it does alone.
        if characters == "g" {
            pendingG = now
            return .prefix
        }
        return Self.single[characters]
    }

    /// G then: Inbox, All (Linear's "all issues"), Recently Deleted (Linear's archive).
    static let goTo: [String: ViewKind] = ["i": .inbox, "e": .all, "x": .deleted]

    static let single: [String: Command] = [
        " ": .toggleDone, "j": .down, "k": .up, "t": .dueToday, "d": .datePopover, "D": .datePopover, "o": .openLink,
        "s": .statusPopover, "c": .newTask, "/": .search, "?": .shortcuts, "#": .recover,
    ]

    /// ← goes from the list to the sidebar (RESEARCH Part 2, 2), unless a
    /// card or the popover is open (its field takes the arrow).
    public static func leftGoesToSidebar(editing: Bool, popover: Bool) -> Bool {
        !editing && !popover
    }

    /// ⌘K is a second key for Search (Linear's command menu; DECISIONS
    /// 2026-12-14), handled before the menus in the main window only: the
    /// capture panel swallows it as before.
    public static func isSearchAlias(command: Bool, shift: Bool, option: Bool, control: Bool, characters: String?) -> Bool {
        command && !shift && !option && !control && characters?.lowercased() == "k"
    }
}

/// The status popover (the property standard, PLAN 3.5): Todo, In progress,
/// Done in that order; 1, 2, 3 pick at once, ↑ ↓ move, Return picks, Esc
/// cancels (the view's). Opens on the targets' status when they share one.
public struct StatusPopoverState: Equatable, Sendable {
    public static let options = Status.allCases
    public private(set) var highlight: Int

    public init(current: [Status]) {
        let shared = Set(current).count == 1 ? current.first : nil
        highlight = shared.flatMap { Self.options.firstIndex(of: $0) } ?? 0
    }

    /// A digit: its status, or nil.
    public static func status(forKey characters: String) -> Status? {
        Int(characters).flatMap { (1...options.count).contains($0) ? options[$0 - 1] : nil }
    }

    public mutating func down() { highlight = min(highlight + 1, Self.options.count - 1) }
    public mutating func up() { highlight = max(highlight - 1, 0) }
    public var picked: Status { Self.options[highlight] }
}

/// The capture panel's Command keys. No main-window command may fire while
/// the panel is key (RESEARCH Part 2): ⌘N or ⌘1 never touch the hidden main
/// window and ⌘Q does not quit Doot from another app. The pasteboard and undo
/// keys are sent as actions, ⌃⌘Space opens Emoji & Symbols, and every other
/// Command key goes to the field as a key press, so its text bindings
/// (⌘← ⌘→ ⌘⌫ ⌘↑ ⌘↓) work and the rest do nothing.
public enum CaptureKeys {
    public enum Action: Equatable, Sendable {
        /// Send this action selector to the first responder.
        case send(String)
        /// ⌘V: paste, then mark what came in as not read for dates.
        case paste
        /// ⌘↩: save, as Return does (Linear touch 1).
        case save
        /// ⇧⌘↩: save and add another, as ⇧Return does in the title; the
        /// one key for it from the note, where ⇧Return is a new line.
        case saveAndAddAnother
        /// Hand the key press to the field editor.
        case toField
    }

    /// The key's letter. On a non-Latin input source the characters are not
    /// Latin, so fall back to the key's place on a US keyboard.
    public static func key(characters: String?, keyCode: UInt16) -> String? {
        let chars = characters?.lowercased()
        if let chars, chars.unicodeScalars.allSatisfy(\.isASCII) { return chars }
        return [7: "x", 8: "c", 9: "v", 0: "a", 6: "z", 49: " "][Int(keyCode)]
    }

    /// nil = not a Command key: the panel hands it on as usual.
    /// `characters` is the event's characters ignoring modifiers.
    public static func action(command: Bool, shift: Bool = false, option: Bool = false, control: Bool = false,
                              characters: String?, keyCode: UInt16) -> Action? {
        guard command else { return nil }
        switch (shift, option, control, key(characters: characters, keyCode: keyCode)) {
        case (false, false, false, "x"): return .send("cut:")
        case (false, false, false, "c"): return .send("copy:")
        case (false, false, false, "v"): return .paste
        case (false, false, false, "a"): return .send("selectAll:")
        case (false, false, false, "\r"): return .save
        case (true, false, false, "\r"): return .saveAndAddAnother
        case (false, false, false, "z"): return .send("undo:")
        case (true, false, false, "z"): return .send("redo:")
        case (false, false, true, " "): return .send("orderFrontCharacterPalette:")
        case (false, false, false, let k?) where isDelete(k): return .send("deleteToBeginningOfLine:")
        default: return .toField
        }
    }

    /// ⌫ by name: the key binding is for U+007F, and some events carry U+0008.
    static func isDelete(_ key: String) -> Bool { key == "\u{7f}" || key == "\u{8}" }

    /// A text field that has the keys (a card's title or note, the search
    /// field) owns ⌘⌫ and its ⇧ and ⌥ forms, as the panel's field does (`action`): the
    /// text system's line delete, never the menu's Delete Task (user report
    /// 2026-12-10: ⌘⌫ in a card deleted the task). Delete Task by keyboard
    /// is for the list only.
    public static func fieldOwns(command: Bool, characters: String?, keyCode: UInt16) -> Bool {
        command && (key(characters: characters, keyCode: keyCode).map(isDelete) ?? false)
    }
}

/// Moving between a draft's title and its note (RESEARCH Part 5, 3), the
/// same in the capture panel, the ⌘N card and an open task's card. The
/// keys arrive as the text system's action names, so a modified arrow
/// (⇧↓ selects, ⌘↓ goes to the end) is another name and stays in the field.
public enum DraftKeys {
    public enum Move: Equatable, Sendable {
        /// To the note: ↓ with the cursor at its start (the next line),
        /// Tab with it where it was.
        case toNote(atStart: Bool)
        /// To the title, cursor at its end.
        case toTitle
        /// Swallowed: Tab in the note, the last stop.
        case stay
    }

    /// The title field's key; nil = the field handles it. `composing`: an
    /// input method has marked text, and the arrows are its own.
    public static func fromTitle(_ selector: String, shift: Bool, composing: Bool = false) -> Move? {
        switch selector {
        case "moveDown:" where !composing: .toNote(atStart: true)
        case "insertTab:" where !shift: .toNote(atStart: false)
        default: nil
        }
    }

    /// The note's key; nil = the note handles it. `onFirstLine`: the cursor
    /// is on the note's first line as drawn (a wrapped line counts).
    public static func fromNote(_ selector: String, shift: Bool, empty: Bool, onFirstLine: Bool,
                                composing: Bool = false) -> Move? {
        switch selector {
        case "moveUp:" where onFirstLine && !composing: .toTitle
        case "insertBacktab:": .toTitle
        case "insertTab:": shift ? .toTitle : .stay
        case "deleteBackward:" where empty: .toTitle
        default: nil
        }
    }
}
