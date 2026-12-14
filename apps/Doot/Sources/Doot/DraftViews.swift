import AppKit
import DootCore
import SwiftUI

// The new-task draft's views, shared by the capture panel and the main
// window's ⌘N card (user rule: one implementation). The draft itself is
// `CaptureDraft` (DootCore); these only draw it and route its keys.

/// What the title field reports. The owner applies each to its draft.
struct DraftFieldActions {
    var text: (String) -> Void
    /// A paste (⌘V, Edit > Paste, right-click, a drop): the text before and
    /// after, so the pasted words are not read for dates and a link in them
    /// becomes the chip; the page title the clipboard carried, on ⌘V.
    var paste: (_ before: String, _ after: String, _ clipboardTitle: String?) -> Void
    /// Return; `true` with Shift (save and add another).
    var submit: (_ shift: Bool) -> Void
    var cancel: () -> Void
    /// ⌫ at the start of the field while there is a chip: the link, then the date.
    var removeChip: () -> Void
    /// The field stopped being edited (focus left it).
    var endEditing: () -> Void = {}
    /// Tab or ↓: to the note, `true` with the cursor at its start (↓)
    /// (nil: the keys do what they always do).
    var toNote: ((_ atStart: Bool) -> Void)?
}

/// The title field: an `NSTextField`, so Return, ⇧Return and Esc arrive as
/// commands the owner can tell apart (SwiftUI's `onSubmit` cannot see
/// Shift), and the panel can focus it directly. The date phrase is tinted
/// in the accent colour, drawing only (the field's text has no attributes).
///
/// Also the title of an existing task's card (`text` with no date phrase or
/// chip): one field everywhere, and no field box in dark (review M2 nit).
struct DraftField: NSViewRepresentable {
    let text: String
    /// The date phrase to tint.
    var match: NSRange?
    var hasChip = false
    var label = "New task"
    let font: NSFont
    let actions: DraftFieldActions
    /// A field for a link, not words: no autocorrection, substitutions or
    /// text replacement (the link popover).
    var plain = false
    var placeholder = "New task"
    /// Called once with the field, so the owner can focus it.
    var made: (NSTextField) -> Void = { _ in }

    /// A new task's draft: its text, phrase and chips.
    init(draft: CaptureDraft, font: NSFont, actions: DraftFieldActions, made: @escaping (NSTextField) -> Void = { _ in }) {
        self.init(text: draft.text, match: draft.match?.range, hasChip: draft.hasChip, font: font, actions: actions, made: made)
    }

    init(text: String, match: NSRange? = nil, hasChip: Bool = false, label: String = "New task", font: NSFont,
         actions: DraftFieldActions, plain: Bool = false, placeholder: String = "New task",
         made: @escaping (NSTextField) -> Void = { _ in }) {
        (self.text, self.match, self.hasChip, self.label, self.font, self.actions, self.made) =
            (text, match, hasChip, label, font, actions, made)
        (self.plain, self.placeholder) = (plain, placeholder)
    }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        let cell = DraftFieldCell(textCell: "")
        (cell.isEditable, cell.isSelectable, cell.isScrollable, cell.wraps) = (true, true, true, false)
        cell.plain = plain
        field.cell = cell
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = font
        field.placeholderString = placeholder
        field.lineBreakMode = .byTruncatingHead
        field.cell?.usesSingleLineMode = true
        field.delegate = context.coordinator
        field.setAccessibilityLabel(label)
        made(field)
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.actions = actions
        context.coordinator.hasChip = hasChip
        if field.stringValue != text { field.stringValue = text }
        context.coordinator.last = text
        tint(field)
    }

    private func tint(_ field: NSTextField) {
        guard let editor = field.currentEditor() as? NSTextView, let layout = editor.layoutManager else { return }
        let all = NSRange(location: 0, length: (editor.string as NSString).length)
        layout.removeTemporaryAttribute(.foregroundColor, forCharacterRange: all)
        if let range = match, NSMaxRange(range) <= all.length {
            layout.addTemporaryAttribute(.foregroundColor, value: NSColor.controlAccentColor, forCharacterRange: range)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(actions: actions) }

    /// The page title a browser put on the pasteboard beside the link. Read
    /// only while a ⌘V is being handled: that read is user-initiated and
    /// paste-related, which the pasteboard privacy alert exempts (NSPasteboard.h).
    /// Any other paste (menu, drop) gets no clipboard title. Drive replaces it.
    static var clipboardTitle: () -> String? = {
        guard let e = NSApp.currentEvent, e.type == .keyDown, e.modifierFlags.contains(.command),
              CaptureKeys.key(characters: e.charactersIgnoringModifiers, keyCode: e.keyCode) == "v" else { return nil }
        let pb = NSPasteboard.general
        return LinkRules.pasteboardTitle(
            urlName: pb.string(forType: NSPasteboard.PasteboardType("public.url-name")),
            urlsWithTitles: pb.propertyList(forType: NSPasteboard.PasteboardType("WebURLsWithTitlesPboardType")) as? [[String]])
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var actions: DraftFieldActions
        var hasChip = false
        /// The text before the latest change: what a paste went into.
        var last = ""

        init(actions: DraftFieldActions) {
            self.actions = actions
        }

        func controlTextDidChange(_ note: Notification) {
            let field = note.object as? NSTextField
            let text = field?.stringValue ?? ""
            // A paste is the paste action itself (⌘V, Edit > Paste, right-click,
            // a drop), never the size of the change: ⌘Z restoring text,
            // autocorrect, text replacement, dictation and input methods are
            // typing, and their dates are read (review M5 must-fix 1).
            if (field?.currentEditor() as? DraftFieldEditor)?.isPasting == true {
                actions.paste(last, text, DraftField.clipboardTitle())
            } else {
                actions.text(text)
            }
            last = text
        }

        func controlTextDidEndEditing(_ note: Notification) {
            actions.endEditing()
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.insertNewline(_:)):
                actions.submit(NSApp.currentEvent?.modifierFlags.contains(.shift) == true)
            case #selector(NSResponder.cancelOperation(_:)):
                actions.cancel()
            // ⌫ at the start of the field removes the last chip (PLAN 7).
            case #selector(NSResponder.deleteBackward(_:))
                where hasChip && textView.selectedRange() == NSRange(location: 0, length: 0):
                actions.removeChip()
            // Tab and ↓ to the note (DraftKeys).
            default:
                guard let toNote = actions.toNote, case .toNote(let atStart) = DraftKeys.fromTitle(
                    NSStringFromSelector(selector), shift: NSApp.currentEvent?.modifierFlags.contains(.shift) == true,
                    composing: textView.hasMarkedText())
                else { return false }
                toNote(atStart)
            }
            return true
        }
    }
}

/// The field editor of every draft field: it knows when the change under
/// way is a paste. One per window, made by `DraftFieldCell`.
/// A text view whose typing undo is its own, never on the window's stack:
/// there it outlived the card and ⌘Z crashed on a freed view (review M6
/// must-fix 1). ⌘Z and ⇧⌘Z undo typing while there is typing to undo, then
/// pass to the window (the list's undo).
class OwnUndoTextView: NSTextView {
    let typingUndo = UndoManager()
    override var undoManager: UndoManager? { typingUndo }

    @objc func undo(_ sender: Any?) { typingUndo.undo() }
    @objc func redo(_ sender: Any?) { typingUndo.redo() }

    nonisolated override func responds(to selector: Selector!) -> Bool {
        if selector == #selector(undo(_:)) { return MainActor.assumeIsolated { typingUndo.canUndo } }
        if selector == #selector(redo(_:)) { return MainActor.assumeIsolated { typingUndo.canRedo } }
        return super.responds(to: selector)
    }
}

final class DraftFieldEditor: OwnUndoTextView {
    private(set) var isPasting = false

    /// No box of its own: the cell turns the editor's background back on
    /// each time it starts editing, and a text view's default showed as a
    /// darker rectangle behind the title in dark mode (release review
    /// should-fix 2). The field blends with the card, as the note does.
    override var drawsBackground: Bool {
        get { false }
        set {}
    }

    /// Emptied when the field stops being edited (one editor serves every card).
    override func resignFirstResponder() -> Bool {
        let ok = super.resignFirstResponder()
        if ok { typingUndo.removeAllActions() }
        return ok
    }

    private func pasting<T>(_ body: () -> T) -> T {
        isPasting = true
        defer { isPasting = false }
        return body()
    }

    override func paste(_ sender: Any?) { pasting { super.paste(sender) } }
    override func pasteAsPlainText(_ sender: Any?) { pasting { super.pasteAsPlainText(sender) } }
    override func pasteAsRichText(_ sender: Any?) { pasting { super.pasteAsRichText(sender) } }
    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool { pasting { super.performDragOperation(sender) } }

    /// ⇧⌘↩ saves and adds another (RESEARCH Part 5, 3) where no menu item
    /// has it (the ⌘N card): it reaches the field as ⇧Return does. In the
    /// capture panel `CaptureKeys` sees it first.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let mods = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard window?.firstResponder === self, event.keyCode == 36, mods == [.command, .shift] else {
            return super.performKeyEquivalent(with: event)
        }
        doCommand(by: #selector(insertNewline(_:)))
        return true
    }

    #if DEBUG
    /// Drive's `paste` step: one insertion that counts as a paste, with no pasteboard.
    func insertAsPaste(_ text: String) { pasting { insertText(text, replacementRange: selectedRange()) } }
    #endif
}

/// Gives the draft field a `DraftFieldEditor` (`NSCell.fieldEditor(for:)`).
final class DraftFieldCell: NSTextFieldCell {
    private static let editors = NSMapTable<NSWindow, DraftFieldEditor>.weakToStrongObjects()
    /// `DraftField.plain`: the editor makes no substitutions while it edits this field.
    var plain = false

    override func fieldEditor(for controlView: NSView) -> NSTextView? {
        guard let window = controlView.window else { return nil }
        let editor = Self.editors.object(forKey: window) ?? {
            let editor = DraftFieldEditor()
            editor.isFieldEditor = true
            Self.editors.setObject(editor, forKey: window)
            return editor
        }()
        if plain {
            (editor.isAutomaticSpellingCorrectionEnabled, editor.isAutomaticTextReplacementEnabled,
             editor.isAutomaticQuoteSubstitutionEnabled, editor.isAutomaticDashSubstitutionEnabled,
             editor.isAutomaticLinkDetectionEnabled, editor.isContinuousSpellCheckingEnabled,
             editor.isAutomaticTextCompletionEnabled) = (false, false, false, false, false, false, false)
        }
        return editor
    }
}

/// Where the title's text starts in a draft (the capture panel, the ⌘N card,
/// an open card), so the note, chips and hints start at the same x and the
/// note's first character sits under the title's (user report 2026-12-10).
/// Measured from the field, not summed from glyph widths and spacings: the
/// sum was 4 pt off in both cards (the glyph's negative padding).
enum DraftColumn {
    /// The coordinate space of the draft's stack.
    nonisolated static let space = "draftColumn"
    /// Before the first layout pass.
    static let initial: CGFloat = 24
}

extension View {
    /// On the title field: its x in the draft's stack (`DraftColumn`).
    func draftTitleX(_ x: Binding<CGFloat>) -> some View {
        onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(DraftColumn.space)).minX } action: { x.wrappedValue = $0 }
    }

    /// On the draft's stack, before its outer padding.
    func draftColumn() -> some View { coordinateSpace(.named(DraftColumn.space)) }
}

/// The draft's vertical rhythm (user report 2026-12-10: "feels tight"), one
/// place for the capture panel, the ⌘N card and an open card: title, note,
/// chips row, then the key hints when the draft has them.
struct DraftRhythm {
    var titleToNote: CGFloat = 8
    /// From the note (or the title, while the panel's note is hidden) to the chips.
    var toChips: CGFloat = 12
    var chipsToHints: CGFloat = 10

    /// Both cards (13 pt title).
    static let card = DraftRhythm()
    /// The panel's 22 pt title keeps its wider gaps (it was never tight).
    static let panel = DraftRhythm(titleToNote: 16, toChips: 16)
    /// A card's padding above the title and below its last row.
    static let cardPadding: CGFloat = 15
}

/// The draft's rows in a `DraftRhythm`, in the draft's coordinate space
/// (`DraftColumn`). A missing note (`if` false) takes no space.
struct DraftStack<Title: View, Note: View, Chips: View, Hints: View>: View {
    var rhythm = DraftRhythm.card
    @ViewBuilder let title: Title
    @ViewBuilder let note: Note
    @ViewBuilder let chips: Chips
    @ViewBuilder let hints: Hints

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            title
            note.padding(.top, rhythm.titleToNote)
            chips.padding(.top, rhythm.toChips)
            hints.padding(.top, rhythm.chipsToHints)
        }
        .draftColumn()
    }
}

extension DraftStack where Hints == EmptyView {
    /// No hints row (an open card, whose ⌘↩ sits on the chips row; the panel,
    /// whose hints are under its hairline).
    init(rhythm: DraftRhythm = .card, @ViewBuilder title: () -> Title, @ViewBuilder note: () -> Note,
         @ViewBuilder chips: () -> Chips) {
        self.init(rhythm: rhythm, title: title, note: note, chips: chips, hints: { EmptyView() })
    }
}

/// What the note reports. The owner applies each to its draft.
struct DraftNoteActions {
    var text: (String) -> Void
    /// ⇧Tab, ↑ on the first line, or ⌫ in an empty note: back to the
    /// title, cursor at its end.
    var backToTitle: () -> Void
    var cancel: () -> Void
    /// ⌘↩ (`false`) and ⇧⌘↩ (`true`) where no menu item takes them first.
    var submit: (_ shift: Bool) -> Void
    /// The note took (`true`) or lost the keys.
    var focus: (Bool) -> Void = { _ in }
}

/// The note under the title (RESEARCH Part 5, option B): plain text, Return
/// is a new line, placeholder "Notes", growing to six lines, then scrolling.
/// One view for the capture panel, the ⌘N card and an existing task's card.
struct DraftNote: NSViewRepresentable {
    let text: String
    let font: NSFont
    /// The metadata grey in a card (4.5:1 and up, PLAN 9.1); on the panel's
    /// glass the softened label colour, as the key hints use.
    var color: NSColor = .metadata
    let actions: DraftNoteActions
    var made: (DraftNoteTextView) -> Void = { _ in }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        let view = DraftNoteTextView(frame: scroll.contentView.bounds)
        view.autoresizingMask = [.width]
        view.isVerticallyResizable = true
        view.textContainer?.widthTracksTextView = true
        view.textContainer?.lineFragmentPadding = 0
        view.textContainerInset = .zero
        view.drawsBackground = false
        view.isRichText = false
        view.importsGraphics = false
        view.allowsUndo = true
        view.isAutomaticLinkDetectionEnabled = false
        view.font = font
        view.textColor = color
        view.delegate = context.coordinator
        view.setAccessibilityLabel("Notes")
        view.setValue(NSAttributedString(string: "Notes", attributes: [.font: font, .foregroundColor: NSColor.placeholderTextColor]),
                      forKey: "placeholderAttributedString")
        view.coordinator = context.coordinator
        scroll.documentView = view
        made(view)
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.actions = actions
        guard let view = scroll.documentView as? DraftNoteTextView else { return }
        if view.string != text { view.string = text }
    }

    /// One line empty, up to six as it grows.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView scroll: NSScrollView, context: Context) -> CGSize? {
        guard let view = scroll.documentView as? NSTextView, let layout = view.layoutManager,
              let container = view.textContainer else { return nil }
        let width = proposal.width ?? 400
        container.size = NSSize(width: width, height: .greatestFiniteMagnitude)
        layout.ensureLayout(for: container)
        let line = layout.defaultLineHeight(for: font)
        let used = layout.usedRect(for: container).height
        return CGSize(width: width, height: min(max(used, line), line * 6).rounded(.up))
    }

    func makeCoordinator() -> Coordinator { Coordinator(actions: actions) }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var actions: DraftNoteActions
        init(actions: DraftNoteActions) { self.actions = actions }

        func textDidChange(_ note: Notification) {
            actions.text((note.object as? NSTextView)?.string ?? "")
        }

        private var shiftHeld: Bool { NSApp.currentEvent?.modifierFlags.contains(.shift) == true }

        func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            if selector == #selector(NSResponder.cancelOperation(_:)) {
                actions.cancel()
                return true
            }
            // ⇧Tab, ⌫ in an empty note, ↑ on its first line: to the title (DraftKeys).
            switch DraftKeys.fromNote(NSStringFromSelector(selector), shift: shiftHeld, empty: textView.string.isEmpty,
                                      onFirstLine: Self.onFirstLine(textView), composing: textView.hasMarkedText()) {
            case .toTitle: actions.backToTitle()
            case .stay: break
            case .toNote, nil: return false
            }
            return true
        }

        /// The cursor is on the first line as drawn: a wrapped first
        /// paragraph's second line is not (↑ moves up inside the note).
        static func onFirstLine(_ view: NSTextView) -> Bool {
            let caret = view.selectedRange().location
            guard caret > 0, let layout = view.layoutManager else { return true }
            let glyph = layout.glyphIndexForCharacter(at: caret)
            // Past the last glyph (the cursor at the end): the last line's.
            let rect = glyph < layout.numberOfGlyphs ? layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
                : layout.extraLineFragmentTextContainer != nil ? layout.extraLineFragmentRect
                : layout.lineFragmentRect(forGlyphAt: layout.numberOfGlyphs - 1, effectiveRange: nil)
            return rect.minY <= layout.lineFragmentRect(forGlyphAt: 0, effectiveRange: nil).minY
        }
    }
}

/// The note's text view: knows when it has the keys, and takes ⌘↩ and ⇧⌘↩.
final class DraftNoteTextView: OwnUndoTextView {
    weak var coordinator: DraftNote.Coordinator?

    /// Whether a note has the keys in the key window (a card stays open
    /// while focus moves between its title and its note).
    static var isFocused: Bool { NSApp.keyWindow?.firstResponder is DraftNoteTextView }

    override func becomeFirstResponder() -> Bool {
        let ok = super.becomeFirstResponder()
        if ok { coordinator?.actions.focus(true) }
        return ok
    }

    override func resignFirstResponder() -> Bool {
        let ok = super.resignFirstResponder()
        if ok { coordinator?.actions.focus(false) }
        return ok
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let mods = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard window?.firstResponder === self, event.keyCode == 36, mods == [.command] || mods == [.command, .shift] else {
            return super.performKeyEquivalent(with: event)
        }
        coordinator?.actions.submit(mods.contains(.shift))
        return true
    }

    /// Plain text only: a pasted image or styled text comes in as text.
    override var readablePasteboardTypes: [NSPasteboard.PasteboardType] { [.string] }
}

/// A new task's properties (Linear's new-issue pills, user request
/// 2026-12-14; PLAN 3.5): status, date and link, always shown under the
/// title in the capture panel and the ⌘N card. An empty one is a dim
/// placeholder ("Add date"); each opens its popover; a filled date or link
/// keeps its x (and ⌫ at the start of the title). Then "Fetching title…",
/// or on an empty field "Link on clipboard: press ⌘V".
enum DraftPill: Hashable { case status, date, link }

struct DraftPills<StatusPop: View, DatePop: View, LinkPop: View>: View {
    let draft: CaptureDraft
    /// Each pill's tooltip: the action and the keys that work where it is.
    let tips: [DraftPill: (text: String, keys: [String])]
    let open: (DraftPill) -> Void
    let shown: (DraftPill) -> Binding<Bool>
    let removeDate: () -> Void
    let removeLink: () -> Void
    @ViewBuilder let statusPopover: () -> StatusPop
    @ViewBuilder let datePopover: () -> DatePop
    @ViewBuilder let linkPopover: () -> LinkPop

    var body: some View {
        let date = draft.pillDateText
        let spoken = draft.pillDue.map { DateRules.format($0.start(in: draft.calendar), "EEEE d MMMM", draft.calendar) }
        HStack(spacing: 8) {
            Pill(symbol: draft.status.symbol, text: draft.status.title, empty: false, spoken: "Status, \(draft.status.title)",
                 tip: tips[.status] ?? ("Status", []), action: { open(.status) })
                .popover(isPresented: shown(.status), arrowEdge: .bottom) { statusPopover() }
            Pill(symbol: "calendar", text: date ?? "Add date", empty: date == nil, spoken: "Date, \(spoken ?? "add date")",
                 tip: tips[.date] ?? ("Date", []), action: { open(.date) }, remove: draft.pillDue == nil ? nil : removeDate)
                .popover(isPresented: shown(.date), arrowEdge: .bottom) { datePopover() }
            Pill(symbol: "link", text: draft.link?.label ?? "Add link", empty: draft.link == nil,
                 spoken: draft.link.map { LinkService.spoken($0.url, label: $0.label) } ?? "Link, add link", tip: tips[.link] ?? ("Link", []),
                 action: { open(.link) },
                 remove: draft.link == nil ? nil : removeLink, fetching: draft.linkStatus != nil, linkURL: draft.link?.url)
                .popover(isPresented: shown(.link), arrowEdge: .bottom) { linkPopover() }
            if let status = draft.linkStatus {
                Text(status).font(.system(size: 12)).foregroundStyle(.primary.opacity(0.7))
            }
            if let hint = draft.clipboardHint {
                Label(hint, systemImage: "link")
                    .font(.system(size: 12))
                    .foregroundStyle(.primary.opacity(0.7))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }
}

/// One pill: a button with its glyph and text (dim when empty), and an x
/// when it can be emptied. The look of the saved card's chips.
struct Pill: View {
    let symbol: String
    let text: String
    let empty: Bool
    let spoken: String
    let tip: (text: String, keys: [String])
    let action: () -> Void
    var remove: (() -> Void)?
    var fetching = false
    /// The link pill: the service's icon in place of the chain (`LinkIcon`).
    var linkURL: URL?

    var body: some View {
        HStack(spacing: 0) {
            Button(action: action) {
                HStack(spacing: 6) {
                    if fetching {
                        ProgressView().controlSize(.mini)
                    } else if linkURL != nil {
                        // The font sizes the chain when there is no mark.
                        LinkIcon(url: linkURL, size: 10).font(.system(size: 11))
                    } else {
                        Image(systemName: symbol).font(.system(size: 11))
                    }
                    Text(text)
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: 220, alignment: .leading)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .padding(.leading, 9).padding(.trailing, remove == nil ? 9 : 2)
                .frame(height: 24)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // Dim, but at the hints' 0.8 on glass, which passed contrast (RELEASE).
            .foregroundStyle(empty ? AnyShapeStyle(.primary.opacity(0.8)) : AnyShapeStyle(.primary))
            .keyTooltip(tip.text, keys: tip.keys)
            .accessibilityLabel(spoken)
            if let remove {
                Button(action: remove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.primary.opacity(0.7))
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, 2)
                .help("Remove (⌫ at the start of the title)")
                .accessibilityLabel("Remove \(spoken)")
            }
        }
        .background(Capsule().fill(Color(red: 120 / 255, green: 120 / 255, blue: 140 / 255).opacity(empty ? 0.07 : 0.14)))
    }
}

/// The footer: "Added: …" for a moment after ⇧Return (Linear touch 3) on
/// the left, the key hints for the draft's state on the right.
struct DraftHints: View {
    let draft: CaptureDraft
    var dismissAdded: () -> Void = {}

    var body: some View {
        HStack(spacing: 14) {
            if let added = draft.added {
                Text("Added: \(added)")
                    .font(.subheadline)
                    .foregroundStyle(.primary.opacity(0.8))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .task(id: added) {
                        try? await Task.sleep(for: .seconds(3))
                        if !Task.isCancelled { dismissAdded() }
                    }
            }
            Spacer(minLength: 8)
            // The longest footer that fits on one line; a narrow card drops
            // the least needed hints rather than wrapping each label.
            ViewThatFits(in: .horizontal) {
                ForEach(Array(draft.hintsByWidth.enumerated()), id: \.offset) { _, hints in
                    HStack(spacing: 14) {
                        ForEach(hints, id: \.label) { KeyHint(keys: $0.keys, label: $0.label).fixedSize() }
                    }
                }
            }
        }
    }
}

/// A link's icon (user decision 2026-12-14): the service's mark for GitHub,
/// Basecamp, Google Docs, Sheets and Slides, Linear and Slack, bundled as
/// template images (they tint like an SF Symbol), else the chain. Matched by
/// `LinkService` from the link alone; nothing is fetched. `size` is the
/// mark's box, set to the symbol it stands beside (the marks fill a 24 pt
/// square edge to edge, a symbol sits inside its font's cap height). One
/// fixed frame in every branch, so nothing beside it shifts. A missing
/// asset (the `swift build` binary has no asset catalog: make run, drive,
/// snapshots) draws the chain; `service.symbol` only stands in when a
/// service has no mark on purpose (`assetName` nil, Slack's fallback).
struct LinkIcon: View {
    let url: URL?
    var size: CGFloat

    var body: some View {
        Group {
            let service = LinkService.of(url)
            if let name = service?.assetName {
                if NSImage(named: name) != nil {
                    Image(name).renderingMode(.template).resizable().scaledToFit()
                } else {
                    Image(systemName: "link")
                }
            } else if let service {
                Image(systemName: service.symbol)
            } else {
                Image(systemName: "link")
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
