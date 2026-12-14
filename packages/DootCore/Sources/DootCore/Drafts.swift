import Foundation

/// The draft of a new task: the capture panel's field and the main window's
/// ⌘N card. One implementation for both entry points (user rule,
/// 2026-12-10): the text as typed, the ranges not read for dates, the date
/// chip, the link chip and its title, the footer hints and the save decision.
///
/// The text stays as typed; the last date phrase in it (PLAN 6) is shown as
/// a chip and taken out of the title on save. Removing the chip leaves the
/// words in the title, not read as a date again where they stand.
///
/// A pasted link becomes the link chip (PLAN 5). With nothing else in the
/// field its title goes in as text: the clipboard's, else the host rule's at
/// once, and the fetched one replaces it later unless the user changed it.
@MainActor
public struct CaptureDraft: Equatable {
    public private(set) var text = ""
    /// The date phrase the draft will save as its due day.
    public private(set) var match: DateParser.Match?
    /// The date kept from the last task by ⇧Return (Linear touch 2): a chip
    /// with no words in the text. A typed date wins over it.
    public private(set) var keptDue: CalendarDay?
    /// The link chip.
    public private(set) var link: Link?
    /// The status pill (Linear's new-issue pills, 2026-12-14): Todo unless
    /// picked. Back to Todo after each save.
    public private(set) var status: Status = .todo
    /// The date pill was emptied (its x, ⌫, or No date in its popover): the
    /// view's day (`defaultDue`) no longer applies. A typed date still wins.
    public private(set) var noDate = false
    /// Planned for today (⌘T on a ⌘N card; DECISIONS 2026-12-15): saved
    /// with the task. Not carried by ⇧Return.
    public private(set) var plannedDay: CalendarDay?
    /// "Added: …" after ⇧Return (Linear touch 3), until the next edit.
    public private(set) var added: String?
    /// The plain-text note (RESEARCH Part 5, option B). Saved trimmed; a
    /// blank note is no note.
    public private(set) var note = ""
    /// The panel shows the note area: hidden until Tab, closed again by ⌫ or
    /// ⇧Tab in an empty note. The ⌘N card always shows it.
    public var noteOpen = false
    /// The note has the keys: the footer says ⌘↩ saves (Return is a new line).
    public var noteFocused = false
    /// What VoiceOver should say after the last edit: "Deadline set to
    /// Friday 11 December" when the date changed to a new day, "Added: …"
    /// after ⇧Return, else nil.
    public private(set) var announcement: String?
    /// "Today" for the parser and the chip, read at the next edit.
    public var today: Date
    public var calendar: Calendar
    /// The due day when no date is typed: nil for the capture panel (the
    /// Inbox); the view's day for ⌘N in Today or Upcoming.
    public var defaultDue: CalendarDay?
    /// Settings > Fetch Link Titles, set by the owner before each edit.
    public var fetchEnabled = false
    /// A web link is on the clipboard (`detectPatterns`, content unread):
    /// the empty field says "Link on clipboard: press ⌘V" (PLAN 4, 8.3).
    public var clipboardHasLink = false
    /// Where the text is not read for dates: phrases removed with ⌫, and
    /// pasted text (PLAN 6: only typed text is parsed). Moved with each edit;
    /// cleared with the text.
    private var ignored: [NSRange] = []

    public struct Link: Equatable, Sendable {
        public var url: URL
        /// The title the draft put in the text and where it is now; nil when
        /// the typed text is the title. Only an unchanged title is replaced.
        public var title: String?
        var titleRange: NSRange?
        /// The fetch under way, if any.
        public var fetch: FetchRequest?

        /// The chip's label: "linear.app/…/ENG-482".
        public var label: String { ListRules.linkChipLabel(url) ?? url.absoluteString }
    }

    /// A fetch the owner should start, then report with `fetched`.
    public struct FetchRequest: Equatable, Sendable {
        public let id: UUID
        public let url: URL
        /// The title in the text when it started: a late result renames a
        /// saved task only while its title is still this.
        public let provisional: String
    }

    public init(today: Date, calendar: Calendar, defaultDue: CalendarDay? = nil) {
        (self.today, self.calendar, self.defaultDue) = (today, calendar, defaultDue)
    }

    /// Every edit of the field: moves the ignored ranges through it, then
    /// reparses. A link typed and followed by a space becomes the chip.
    @discardableResult
    public mutating func setText(_ new: String) -> FetchRequest? {
        guard new != text else { announcement = nil; return nil }
        let old = text
        replace(with: new, ignoringInserted: false)
        added = nil
        return link == nil ? typedLink(old: old) : nil
    }

    /// Any paste (⌘V, Edit > Paste, right-click, a drop): date phrases in
    /// what came in are not read (PLAN 6), and a link in it becomes the chip
    /// with the rest of the paste in the title (Linear touch 4). `after` is
    /// the field's text once the paste is in. `clipboardTitle` is the page
    /// title the pasteboard carried, if read.
    @discardableResult
    public mutating func paste(before: String, after: String, clipboardTitle: String? = nil) -> FetchRequest? {
        if before != text { replace(with: before, ignoringInserted: false) }
        added = nil
        let range = DateParser.pastedRange(before: before, after: after)
        let pasted = (after as NSString).substring(with: range)
        guard let split = LinkRules.split(pasted) else {
            replace(with: after, ignoringInserted: true)
            return nil
        }
        let rest = (after as NSString).replacingCharacters(in: range, with: split.text ?? "")
        replace(with: rest, ignoringInserted: true)
        return attach(split.url, clipboardTitle: clipboardTitle)
    }

    /// The fetch for the link chip came back. Replaces the title only if it
    /// is still the one the draft put in. Returns false when the draft no
    /// longer waits for it (saved, discarded, another link): the owner then
    /// offers it to a saved task (`ListState.linkFetched`).
    @discardableResult
    public mutating func fetched(_ request: FetchRequest, _ result: LinkFetch?) -> Bool {
        guard var l = link, l.fetch == request else { return false }
        l.fetch = nil
        let title = LinkRules.title(clipboard: nil, url: l.url, fetched: result?.html.flatMap(LinkRules.pageTitle),
                                    finalURL: result?.finalURL, status: result?.status)
        let ns = text as NSString
        if let auto = l.title, let r = l.titleRange, NSMaxRange(r) <= ns.length, ns.substring(with: r) == auto, title != auto {
            let new = ns.replacingCharacters(in: r, with: title)
            link = nil
            ignored = DateParser.shift(ignored, from: text, to: new)
            ignored.append(NSRange(location: r.location, length: (title as NSString).length))
            text = new
            l.title = title
            l.titleRange = NSRange(location: r.location, length: (title as NSString).length)
            reparse()
        }
        link = l
        return true
    }

    /// The new title for a saved task whose link fetch came back late:
    /// nil when it is the same as what was saved.
    public static func lateTitle(_ request: FetchRequest, _ result: LinkFetch?) -> String? {
        let title = LinkRules.title(clipboard: nil, url: request.url, fetched: result?.html.flatMap(LinkRules.pageTitle),
                                    finalURL: result?.finalURL, status: result?.status)
        return title == request.provisional ? nil : title
    }

    /// The owner said `announcement`: it is not said again on a later change
    /// that makes none (the clipboard flag, "Added" timing out, a fetch).
    public mutating func announced() {
        announcement = nil
    }

    /// Stops waiting for a fetch (an undo snapshot: no spinner forever).
    public mutating func cancelFetch() {
        link?.fetch = nil
    }

    /// The chip's x: the date goes, the words stay in the title, and the
    /// pill falls back to the view's day (as before the pills); on the
    /// view's day itself the pill empties ("Add date").
    public mutating func removeDate() {
        if match == nil, keptDue == nil {
            guard defaultDue != nil, !noDate else { announcement = nil; return }
            noDate = true
            added = nil
            announcement = nil
            return
        }
        if let match { ignored.append(match.range) }
        keptDue = nil
        added = nil
        reparse()
    }

    /// The date popover's No date: empty, whatever was typed or set.
    private mutating func clearDate() {
        if let match { ignored.append(match.range) }
        keptDue = nil
        noDate = true
        added = nil
        reparse()
    }

    /// The date pill's popover (or ⇧⌘T, ⇧⌘D on a ⌘N card): this day, or
    /// none. A typed phrase stops being read; its words stay.
    public mutating func setDate(_ day: CalendarDay?) {
        guard let day else { return clearDate() }
        if let match { ignored.append(match.range) }
        keptDue = day
        noDate = false
        added = nil
        reparse()
    }

    /// ⌘T on a ⌘N card: plan it for `day`, or unplan (nil).
    public mutating func setPlanned(_ day: CalendarDay?) {
        plannedDay = day
        added = nil
        announcement = nil
    }

    /// The status pill's popover.
    public mutating func setStatus(_ new: Status) {
        status = new
        added = nil
        announcement = nil
    }

    /// The link pill's popover: this link, or none. On an empty title it
    /// fills the title as a paste does (and may ask for a fetch); on a typed
    /// title it only sets the link.
    public mutating func setLink(_ url: URL?) -> FetchRequest? {
        guard let url else { removeLink(); return nil }
        added = nil
        // The first link's title, still as the draft put it, goes with it.
        if let old = link, let auto = old.title, let r = old.titleRange, NSMaxRange(r) <= (text as NSString).length,
           (text as NSString).substring(with: r) == auto {
            replace(with: (text as NSString).replacingCharacters(in: r, with: ""), ignoringInserted: true)
        }
        return attach(url, clipboardTitle: nil)
    }

    /// The date the pill shows and a save uses: the typed one, else the one
    /// set or kept, else the view's day unless the pill was emptied.
    public var pillDue: CalendarDay? { match?.day ?? keptDue ?? (noDate ? nil : defaultDue) }

    /// The date pill's text: "Fri 11 Dec", "Planned" for a plan with no
    /// date, or nil for "Add date".
    public var pillDateText: String? {
        pillDue.map { DateParser.chipText($0, now: today, calendar: calendar) } ?? (plannedDay != nil ? "Planned" : nil)
    }

    /// The link chip's x: the link goes, its title stays as text.
    public mutating func removeLink() {
        link = nil
        added = nil
        announcement = nil
    }

    /// ⌫ at the start of the field: the last chip, the link then the date
    /// (RESEARCH Part 2, 5).
    public mutating func removeLastChip() {
        link != nil ? removeLink() : removeDate()
    }

    /// Whether ⌫ at the start of the field removes a chip.
    public var hasChip: Bool { link != nil || pillDue != nil }

    /// The "Added: …" line timed out.
    public mutating func dismissAdded() {
        added = nil
    }

    /// The note's text, as typed.
    public mutating func setNote(_ new: String) {
        guard new != note else { return }
        note = new
        added = nil
        announcement = nil
    }

    /// Tab in the title: the note opens and takes the keys.
    public mutating func openNote() {
        noteOpen = true
        noteFocused = true
    }

    /// ⇧Tab in the note, or ⌫ in an empty one: back to the title. An empty
    /// note closes its area, so the panel looks as before.
    public mutating func leaveNote() {
        noteFocused = false
        if isNoteBlank { noteOpen = false }
    }

    private var isNoteBlank: Bool { note.allSatisfy(\.isWhitespace) }

    public mutating func clear() {
        ignored = []
        text = ""
        note = ""
        noteOpen = false
        noteFocused = false
        link = nil
        keptDue = nil
        noDate = false
        status = .todo
        plannedDay = nil
        added = nil
        reparse()
    }

    public enum Save: Equatable, Sendable {
        /// Save this task; `close` false keeps the panel open, emptied.
        case save(title: String, due: CalendarDay?, url: URL?, note: String, close: Bool, status: Status = .todo,
                  planned: CalendarDay? = nil)
        /// Nothing to save: close.
        case close
        /// Nothing to save and asked to stay open, or a note with no title
        /// (a title is required): beep, keep everything, focus the title.
        case beep
    }

    /// Return and ⌘↩ (`keepOpen` false), ⇧Return. A blank field with no link
    /// saves nothing; Return then just closes. A link with no text saves its
    /// host title. A link typed and never followed by a space is found here.
    /// ⇧Return keeps the date chip and says what was added (Linear touches
    /// 2 and 3); everything else empties.
    public mutating func save(keepOpen: Bool) -> Save {
        var title = DateParser.title(text, removing: match)
        var url = link?.url
        if url == nil, let t = title, let split = LinkRules.split(t) {
            url = split.url
            title = split.text ?? LinkRules.hostTitle(split.url)
        }
        if title == nil, let url { title = LinkRules.hostTitle(url) }
        guard let title else {
            if keepOpen || !isNoteBlank { return .beep }
            clear()
            return .close
        }
        let due = pillDue
        let kept = self.due
        let status = self.status
        let planned = self.plannedDay
        let note = self.note.trimmingCharacters(in: .whitespacesAndNewlines)
        clear()
        if keepOpen {
            keptDue = kept
            added = title
            announcement = "Added: \(title)"
        }
        return .save(title: title, due: due, url: url, note: note, close: !keepOpen, status: status, planned: planned)
    }

    /// Esc: empties the draft and returns what was typed, trimmed, if
    /// anything ("" for a note with no title). The main window offers it
    /// back with undo; the panel drops it.
    public mutating func discard() -> String? {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let hadNote = !isNoteBlank
        clear()
        return typed.isEmpty ? (hadNote ? "" : nil) : typed
    }

    /// The date the chip shows: the typed one, else the one ⇧Return kept.
    public var due: CalendarDay? { match?.day ?? keptDue }

    /// The chip: "Fri 11 Dec".
    public var chipText: String? {
        due.map { DateParser.chipText($0, now: today, calendar: calendar) }
    }

    /// The chip's date, said in words for VoiceOver.
    public var spokenDate: String? {
        due.map { DateRules.format($0.start(in: calendar), "EEEE d MMMM", calendar) }
    }

    /// Beside the link chip while its title is fetched (canvas "Capture,
    /// link pasted").
    public var linkStatus: String? { link?.fetch == nil ? nil : "Fetching title…" }

    /// The chips row's line for an empty field with a link on the clipboard
    /// (canvas "Capture, empty").
    public var clipboardHint: String? {
        clipboardHasLink && isBlank && link == nil && due == nil ? "Link on clipboard: press ⌘V" : nil
    }

    private var isBlank: Bool { text.allSatisfy(\.isWhitespace) }

    public struct Hint: Equatable, Sendable {
        public var keys: [String]
        public var label: String
    }

    /// The footer's hints for the current state (RESEARCH Part 1, 3; Part 2, 5).
    public var hints: [Hint] {
        if noteFocused {
            return [Hint(keys: ["⌘↩"], label: "Save"), Hint(keys: ["⇧⌘↩"], label: "Save and add another"),
                    Hint(keys: ["⇧⇥"], label: "Title"), Hint(keys: ["Esc"], label: "Discard")]
        }
        let start = isBlank ? ["⌫"] : ["⌘←", "⌫"]
        let remove = link != nil ? [Hint(keys: start, label: "Remove link")]
            : pillDue != nil ? [Hint(keys: start, label: "Remove date")] : []
        // The title has the keys: say how to reach the note (user report,
        // 2026-12-10: only Tab worked, and nothing said so).
        let note = Hint(keys: ["↓"], label: "Note")
        if isBlank && link == nil && isNoteBlank { return remove + [note, Hint(keys: ["Esc"], label: "Close")] }
        return remove + [Hint(keys: ["↩"], label: "Save"), Hint(keys: ["⇧↩"], label: "Save and add another"),
                         note, Hint(keys: ["Esc"], label: "Discard")]
    }

    /// The footer from longest to shortest, for a narrow card (a window at
    /// its minimum width): the first that fits is drawn. "Save and add
    /// another" goes first, then the chip's remove hint; Save, Note (or
    /// Title) and Esc always stay.
    public var hintsByWidth: [[Hint]] {
        let shorter = hints.filter { $0.label != "Save and add another" }
        return [hints, shorter, shorter.filter { !$0.label.hasPrefix("Remove") }]
    }

    // MARK: Inside

    /// The text becomes `new`; the ignored ranges and the link's title move
    /// through the edit. With `ignoringInserted` what came in is not read
    /// for dates.
    private mutating func replace(with new: String, ignoringInserted: Bool) {
        ignored = DateParser.shift(ignored, from: text, to: new)
        if ignoringInserted { ignored.append(DateParser.pastedRange(before: text, after: new)) }
        if let r = link?.titleRange { link?.titleRange = DateParser.shift([r], from: text, to: new).first }
        text = new
        reparse()
    }

    /// The link becomes the chip. With nothing else in the field its title
    /// goes in: the clipboard's (no fetch), else the host rule's, and a
    /// fetch is asked for when the setting allows it.
    private mutating func attach(_ url: URL, clipboardTitle: String?) -> FetchRequest? {
        link = Link(url: url)
        guard isBlank else { return nil }
        let clip = LinkRules.clipboardTitle(clipboardTitle)
        let title = clip ?? LinkRules.hostTitle(url)
        replace(with: title, ignoringInserted: true)
        link?.title = title
        link?.titleRange = NSRange(location: 0, length: (title as NSString).length)
        guard clip == nil, LinkFetch.shouldFetch(url, enabled: fetchEnabled) else { return nil }
        let request = FetchRequest(id: UUID(), url: url, provisional: title)
        link?.fetch = request
        return request
    }

    /// A link typed by hand becomes the chip once a space follows it.
    private mutating func typedLink(old: String) -> FetchRequest? {
        let e = DateParser.edit(from: old, to: text)
        let ns = text as NSString
        guard e.removed == 0, e.inserted == 1, ns.substring(with: NSRange(location: e.location, length: 1)) == " " else { return nil }
        // The word before the space.
        let head = ns.substring(to: e.location)
        let start = (head.lastIndex(where: \.isWhitespace).map { head.index(after: $0) } ?? head.startIndex)
        let word = String(head[start...])
        guard let split = LinkRules.split(word), split.text == nil else { return nil }
        let wordRange = NSRange(location: (String(head[..<start]) as NSString).length, length: (word as NSString).length + 1)
        replace(with: ns.replacingCharacters(in: wordRange, with: ""), ignoringInserted: false)
        return attach(split.url, clipboardTitle: nil)
    }

    private mutating func reparse() {
        let old = match
        match = DateParser.parse(text, now: today, calendar: calendar, mode: .title, ignoring: ignored)
        announcement = match.flatMap { m in m.day != old?.day ? spokenDate.map { "Deadline set to \($0)" } : nil }
    }
}

/// The open card's title, for an existing task (Return, ⌘↩, focus loss and
/// Esc). A new task's text is a `CaptureDraft`'s job. The decisions compare
/// with the task's title as stored when the card closes (an undo while the
/// card is open can change it).
public struct TitleDraft: Equatable, Sendable {
    public let id: UUID
    public var text: String
    /// The note as typed in the card.
    public var note: String

    /// Opens with the task's title and note.
    public init(id: UUID, title: String, note: String = "") {
        (self.id, self.text, self.note) = (id, title, note)
    }

    /// The note to store on close, trimmed, or nil when it is the same as
    /// `current`. Unlike the title, a note may be emptied.
    public func commitNote(current: String) -> String? {
        let n = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return n == current ? nil : n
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
