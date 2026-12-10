import Foundation

/// The draft of a new task: the capture panel's field, and (from the next
/// round) the main window's ⌘N row. One implementation for both entry
/// points (user rule, 2026-12-10): the text as typed, the ranges not read
/// for dates, the date match, the footer hints and the save decision.
///
/// The text stays as typed; the last date phrase in it (PLAN 6) is shown as
/// a chip and taken out of the title on save. Removing the chip leaves the
/// words in the title, not read as a date again where they stand.
@MainActor
public struct CaptureDraft: Equatable {
    public private(set) var text = ""
    /// The date phrase the draft will save as its due day.
    public private(set) var match: DateParser.Match?
    /// What VoiceOver should say after the last edit: "Deadline set to
    /// Friday 11 December" when the date changed to a new day, else nil.
    /// The words stay put, so say that a date was found (RESEARCH Part 2, 6).
    public private(set) var announcement: String?
    /// "Today" for the parser and the chip, read at the next edit.
    public var today: Date
    public var calendar: Calendar
    /// The due day when no date is typed: nil for the capture panel (the
    /// Inbox); the view's day for ⌘N in Today or Upcoming.
    public var defaultDue: CalendarDay?
    /// Where the text is not read for dates: phrases removed with ⌫, and
    /// pasted text (PLAN 6: only typed text is parsed). Moved with each edit;
    /// cleared with the text.
    private var ignored: [NSRange] = []

    public init(today: Date, calendar: Calendar, defaultDue: CalendarDay? = nil) {
        (self.today, self.calendar, self.defaultDue) = (today, calendar, defaultDue)
    }

    /// Every edit of the field: moves the ignored ranges through it, then reparses.
    public mutating func setText(_ new: String) {
        guard new != text else { return announcement = nil }
        ignored = DateParser.shift(ignored, from: text, to: new)
        text = new
        reparse()
    }

    /// ⌫ at the start of the field, the chip's x: the words stay in the title.
    public mutating func removeDate() {
        guard let match else { return announcement = nil }
        ignored.append(match.range)
        reparse()
    }

    /// ⌘V: date phrases in what was pasted are not read (PLAN 6). `after` is
    /// the field's text once the paste is in.
    public mutating func paste(before: String, after: String) {
        setText(after)
        ignored.append(DateParser.pastedRange(before: before, after: after))
        reparse()
    }

    public mutating func clear() {
        ignored = []
        text = ""
        reparse()
    }

    public enum Save: Equatable, Sendable {
        /// Save this task; `close` false keeps the panel open, emptied.
        case save(title: String, due: CalendarDay?, close: Bool)
        /// Nothing to save: close.
        case close
        /// Nothing to save and asked to stay open: beep.
        case beep
    }

    /// Return (`keepOpen` false) and ⇧Return. A blank field saves nothing;
    /// Return then just closes. Saving or closing empties the draft.
    public mutating func save(keepOpen: Bool) -> Save {
        guard let title = DateParser.title(text, removing: match) else {
            if keepOpen { return .beep }
            clear()
            return .close
        }
        let due = match?.day ?? defaultDue
        clear()
        return .save(title: title, due: due, close: !keepOpen)
    }

    /// Esc: empties the draft and returns what was typed, trimmed, if
    /// anything. The main window offers it back with undo; the panel drops it.
    public mutating func discard() -> String? {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        clear()
        return typed.isEmpty ? nil : typed
    }

    /// The chip: "Fri 11 Dec".
    public var chipText: String? {
        match.map { DateParser.chipText($0.day, now: today, calendar: calendar) }
    }

    /// The chip's date, said in words for VoiceOver.
    public var spokenDate: String? {
        match.map { DateRules.format($0.day.start(in: calendar), "EEEE d MMMM", calendar) }
    }

    public struct Hint: Equatable, Sendable {
        public var keys: [String]
        public var label: String
    }

    /// The footer's hints for the current state (RESEARCH Part 1, 3; Part 2, 5).
    public var hints: [Hint] {
        if text.allSatisfy(\.isWhitespace) { return [Hint(keys: ["Esc"], label: "Close")] }
        let save = [Hint(keys: ["↩"], label: "Save"), Hint(keys: ["⇧↩"], label: "Save and add another"),
                    Hint(keys: ["Esc"], label: "Discard")]
        return match == nil ? save : [Hint(keys: ["⌘←", "⌫"], label: "Remove date")] + save
    }

    private mutating func reparse() {
        let old = match
        match = DateParser.parse(text, now: today, calendar: calendar, mode: .title, ignoring: ignored)
        announcement = spokenDate.flatMap { match?.day != old?.day ? "Deadline set to \($0)" : nil }
    }
}

/// The open card's title, for an existing task (Return, ⌘↩, focus loss and
/// Esc). A new task's text is a `CaptureDraft`'s job. The decisions compare
/// with the task's title as stored when the card closes (an undo while the
/// card is open can change it).
public struct TitleDraft: Equatable, Sendable {
    public let id: UUID
    public var text: String

    /// Opens with the task's title.
    public init(id: UUID, title: String) {
        (self.id, self.text) = (id, title)
    }

    public enum Commit: Equatable, Sendable { case rename(String), keep }

    /// Return, ⌘↩, focus loss, quit: the trimmed text, unless it is empty or
    /// the same as `current` (an emptied title is left as it was).
    public func commit(current: String) -> Commit {
        let title = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty || title == current ? .keep : .rename(title)
    }

    public enum Cancel: Equatable, Sendable {
        /// Back to `current`; undo ("Undo Revert Title") puts `typed` in.
        case revert(typed: String)
        /// Nothing was changed (or the title was emptied): just close.
        case close
    }

    /// Esc (decided 2026-12-10, no confirmation; undo instead).
    public func cancel(current: String) -> Cancel {
        if case .rename(let typed) = commit(current: current) { return .revert(typed: typed) }
        return .close
    }
}
