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
}

/// The title field: an `NSTextField`, so Return, ⇧Return and Esc arrive as
/// commands the owner can tell apart (SwiftUI's `onSubmit` cannot see
/// Shift), and the panel can focus it directly. The date phrase is tinted
/// in the accent colour, drawing only (the field's text has no attributes).
struct DraftField: NSViewRepresentable {
    let draft: CaptureDraft
    let font: NSFont
    let actions: DraftFieldActions
    /// Called once with the field, so the owner can focus it.
    var made: (NSTextField) -> Void = { _ in }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        let cell = DraftFieldCell(textCell: "")
        (cell.isEditable, cell.isSelectable, cell.isScrollable, cell.wraps) = (true, true, true, false)
        field.cell = cell
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = font
        field.placeholderString = "New task"
        field.lineBreakMode = .byTruncatingHead
        field.cell?.usesSingleLineMode = true
        field.delegate = context.coordinator
        field.setAccessibilityLabel("New task")
        made(field)
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.actions = actions
        context.coordinator.hasChip = draft.hasChip
        if field.stringValue != draft.text { field.stringValue = draft.text }
        context.coordinator.last = draft.text
        tint(field)
    }

    private func tint(_ field: NSTextField) {
        guard let editor = field.currentEditor() as? NSTextView, let layout = editor.layoutManager else { return }
        let all = NSRange(location: 0, length: (editor.string as NSString).length)
        layout.removeTemporaryAttribute(.foregroundColor, forCharacterRange: all)
        if let range = draft.match?.range, NSMaxRange(range) <= all.length {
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
            default:
                return false
            }
            return true
        }
    }
}

/// The field editor of every draft field: it knows when the change under
/// way is a paste. One per window, made by `DraftFieldCell`.
final class DraftFieldEditor: NSTextView {
    private(set) var isPasting = false

    private func pasting<T>(_ body: () -> T) -> T {
        isPasting = true
        defer { isPasting = false }
        return body()
    }

    override func paste(_ sender: Any?) { pasting { super.paste(sender) } }
    override func pasteAsPlainText(_ sender: Any?) { pasting { super.pasteAsPlainText(sender) } }
    override func pasteAsRichText(_ sender: Any?) { pasting { super.pasteAsRichText(sender) } }
    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool { pasting { super.performDragOperation(sender) } }

    #if DEBUG
    /// Drive's `paste` step: one insertion that counts as a paste, with no pasteboard.
    func insertAsPaste(_ text: String) { pasting { insertText(text, replacementRange: selectedRange()) } }
    #endif
}

/// Gives the draft field a `DraftFieldEditor` (`NSCell.fieldEditor(for:)`).
final class DraftFieldCell: NSTextFieldCell {
    private static let editors = NSMapTable<NSWindow, DraftFieldEditor>.weakToStrongObjects()

    override func fieldEditor(for controlView: NSView) -> NSTextView? {
        guard let window = controlView.window else { return nil }
        if let editor = Self.editors.object(forKey: window) { return editor }
        let editor = DraftFieldEditor()
        editor.isFieldEditor = true
        Self.editors.setObject(editor, forKey: window)
        return editor
    }
}

/// The chips row: the date chip, the link chip with "Fetching title…"
/// beside it, or on an empty field "Link on clipboard: press ⌘V" (canvas
/// "Capture, link pasted" and "Capture, empty").
struct DraftChips: View {
    let draft: CaptureDraft
    let removeDate: () -> Void
    let removeLink: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            if let chip = draft.chipText {
                DateChip(text: chip, spoken: draft.spokenDate ?? "", remove: removeDate)
            }
            if let link = draft.link {
                LinkChip(label: link.label, fetching: draft.linkStatus != nil, remove: removeLink)
            }
            if let status = draft.linkStatus {
                Text(status).font(.system(size: 12)).foregroundStyle(.primary.opacity(0.7))
            }
            if let hint = draft.clipboardHint {
                Label(hint, systemImage: "link")
                    .font(.system(size: 12))
                    .foregroundStyle(.primary.opacity(0.7))
            }
            Spacer()
        }
    }
}

/// The link chip: a spinner while the title is fetched, else the link glyph,
/// the label, x. VoiceOver reads "Link, linear.app/…/ENG-482, remove, button".
struct LinkChip: View {
    let label: String
    let fetching: Bool
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            if fetching {
                ProgressView().controlSize(.mini)
            } else {
                Image(systemName: "link").font(.system(size: 11)).foregroundStyle(.primary.opacity(0.7))
            }
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: 280, alignment: .leading)
                .fixedSize(horizontal: true, vertical: false)
            Button(action: remove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.primary.opacity(0.7))
                    .frame(width: 20, height: 20)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Remove link (⌫ at the start of the title)")
        }
        .padding(.leading, 9).padding(.trailing, 2)
        .frame(height: 24)
        .background(Capsule().fill(Color(red: 120 / 255, green: 120 / 255, blue: 140 / 255).opacity(0.14)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Link, \(label), remove")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, remove)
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
            ForEach(draft.hints, id: \.label) { KeyHint(keys: $0.keys, label: $0.label) }
        }
    }
}
