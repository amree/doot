import AppKit
import DootCore
import SwiftUI

// The new-task draft's views, shared by the capture panel and the main
// window's ⌘N card (user rule: one implementation). The draft itself is
// `CaptureDraft` (DootCore); these only draw it and route its keys.

/// What the title field reports. The owner applies each to its draft.
struct DraftFieldActions {
    var text: (String) -> Void
    /// ⌘V: the text before and after, so the pasted words are not read.
    var paste: (_ before: String, _ after: String) -> Void
    /// Return; `true` with Shift (save and add another).
    var submit: (_ shift: Bool) -> Void
    var cancel: () -> Void
    /// ⌫ at the start of the field while there is a date chip.
    var removeDate: () -> Void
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
        context.coordinator.hasDate = draft.match != nil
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

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var actions: DraftFieldActions
        var hasDate = false
        /// The text before the latest change: what a paste went into.
        var last = ""

        init(actions: DraftFieldActions) {
            self.actions = actions
        }

        func controlTextDidChange(_ note: Notification) {
            let text = (note.object as? NSTextField)?.stringValue ?? ""
            // ⌘V (from the panel's key filter or the Edit menu) is the
            // current event while the paste lands in the field.
            if let e = NSApp.currentEvent, e.type == .keyDown, e.modifierFlags.contains(.command),
               CaptureKeys.key(characters: e.charactersIgnoringModifiers, keyCode: e.keyCode) == "v" {
                actions.paste(last, text)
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
            // ⌫ at the start of the field removes the date chip (PLAN 7).
            case #selector(NSResponder.deleteBackward(_:))
                where hasDate && textView.selectedRange() == NSRange(location: 0, length: 0):
                actions.removeDate()
            default:
                return false
            }
            return true
        }
    }
}

/// The chips row: the date chip when a date is typed (the link and note
/// chips join it in M5 and M6).
struct DraftChips: View {
    let draft: CaptureDraft
    let removeDate: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            if let chip = draft.chipText {
                DateChip(text: chip, spoken: draft.spokenDate ?? "", remove: removeDate)
            }
            Spacer()
        }
    }
}

/// The footer's key hints for the draft's state.
struct DraftHints: View {
    let draft: CaptureDraft

    var body: some View {
        HStack(spacing: 14) {
            Spacer()
            ForEach(draft.hints, id: \.label) { KeyHint(keys: $0.keys, label: $0.label) }
        }
    }
}
