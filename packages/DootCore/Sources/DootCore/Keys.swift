import Foundation

/// The list's bare keys (RESEARCH Part 2, 3): handled on the list only, never
/// while a card or the date popover is open, never with a modifier other
/// than Shift. They are not menu key equivalents, so a text field always gets
/// its letters.
public enum ListKeys {
    public enum Command: Equatable, Sendable { case toggleDone, down, up, toggleInProgress, dueToday, datePopover, openLink }

    /// The keys the list routes here: Space, J, K, P, T, D, O.
    public static let keys: [Character] = [" ", "j", "k", "p", "t", "d", "o"]

    /// What one of `keys` does; nil = leave it to the list.
    public static func command(_ key: Character, shiftOnly: Bool, editing: Bool, popover: Bool) -> Command? {
        guard !editing, !popover, shiftOnly else { return nil }
        switch key {
        case " ": return .toggleDone
        case "j": return .down
        case "k": return .up
        case "p": return .toggleInProgress
        case "t": return .dueToday
        case "o": return .openLink
        default: return .datePopover
        }
    }

    /// ← goes from the list to the sidebar (RESEARCH Part 2, 2), unless a
    /// card or the popover is open (its field takes the arrow).
    public static func leftGoesToSidebar(editing: Bool, popover: Bool) -> Bool {
        !editing && !popover
    }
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
