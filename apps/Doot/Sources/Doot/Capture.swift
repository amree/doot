import AppKit
import DootCore
import KeyboardShortcuts
import SwiftUI

/// The capture panel (PLAN 7, 8.3): a floating, non-activating panel over any
/// app, built once at launch and shown with no animation. The hotkey toggles
/// it. Return saves and closes, ⇧Return saves and stays, Esc discards; it
/// also discards when it loses key status. Doot is never activated, so the
/// app you were in gets focus back.
///
/// The typed text stays in the field as typed; the last date phrase in it
/// (PLAN 6) is tinted, shown as a chip, and taken out of the title on save.
/// ⌫ at the start of the field (or the chip's x) removes the chip: the words
/// stay in the title and that phrase is not read as a date again.
@Observable
final class CaptureController: NSObject, NSWindowDelegate {
    var text = "" { didSet { if text != oldValue { reparse() } } }
    /// The date phrase the capture will save as its due day.
    private(set) var match: DateParser.Match?
    /// Phrases (lowercased) not to read as dates: removed with ⌫, or pasted
    /// (PLAN 6: only typed text is parsed). Cleared with the text.
    @ObservationIgnored private var ignored: Set<String> = []
    @ObservationIgnored let model: ListModel
    @ObservationIgnored private(set) var panel: CapturePanel!
    @ObservationIgnored weak var field: NSTextField?
    /// Doot's windows that showing the panel unhid while Doot was hidden (⌘H):
    /// ordered out at once, and hidden again with Doot when the panel closes.
    @ObservationIgnored private var unhidden: [NSWindow] = []
    @ObservationIgnored private var rehideOnClose = false

    /// What the global hotkey runs, kept so drive's `hotkey` step runs the
    /// very closure that was registered (nil until `registerHotkey()`).
    @ObservationIgnored private(set) static var hotkeyAction: (() -> Void)?

    /// Called once at launch. Drive fails if this was never called.
    func registerHotkey() {
        let action = { [weak self] in self?.toggle() ?? () }
        Self.hotkeyAction = action
        KeyboardShortcuts.onKeyDown(for: .capture, action: action)
    }

    init(model: ListModel) {
        self.model = model
        super.init()
        let panel = CapturePanel()
        let host = NSHostingView(rootView: CaptureView(capture: self))
        host.sizingOptions = [.preferredContentSize]
        panel.contentView = host
        panel.setContentSize(host.fittingSize)
        // Rounded like the glass. Without it, once the chips row made the
        // panel taller, its shadow came out square at the corners.
        host.wantsLayer = true
        host.layer?.cornerRadius = 24
        host.layer?.masksToBounds = true
        panel.delegate = self
        self.panel = panel
        NotificationCenter.default.addObserver(self, selector: #selector(didUnhide), name: NSApplication.didUnhideNotification, object: nil)
    }

    @objc private func didUnhide() {
        guard rehideOnClose, isOpen else { return }
        unhidden = NSApp.windows.filter { $0 !== panel && $0.isVisible }
        unhidden.forEach { $0.orderOut(nil) }
    }

    var isOpen: Bool { panel.isVisible }

    /// What the global hotkey calls (and drive's `hotkey` step).
    func toggle() {
        isOpen ? close() : open()
    }

    func open() {
        clear()
        // Centred, top edge in the upper third of the screen with the pointer.
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        if let area = screen?.visibleFrame {
            let size = panel.frame.size
            panel.setFrameTopLeftPoint(NSPoint(x: area.midX - size.width / 2, y: area.maxY - area.height * 0.22))
        }
        // Ordering any window front unhides a hidden app, and the main window
        // came up over the app you were in. The unhide lands a moment later
        // (didUnhide), where those windows are put away again.
        rehideOnClose = NSApp.isHidden
        panel.makeKeyAndOrderFront(nil)
        if let field { panel.makeFirstResponder(field) }
    }

    /// Esc, the hotkey again, losing key status: what was typed is discarded.
    func close() {
        guard isOpen else { return }
        clear()
        panel.undoManager?.removeAllActions()
        panel.orderOut(nil)
        rehide()
    }

    /// Back to hidden, unless Doot came to the front meanwhile (a Dock click).
    private func rehide() {
        guard rehideOnClose else { return }
        rehideOnClose = false
        let windows = unhidden
        unhidden = []
        guard NSWorkspace.shared.frontmostApplication != NSRunningApplication.current else {
            windows.forEach { $0.orderFront(nil) }
            return
        }
        windows.forEach { $0.orderBack(nil) }
        NSApp.hide(nil)
    }

    /// Return (`keepOpen` false) and ⇧Return. A blank field saves nothing;
    /// Return then just closes.
    func save(keepOpen: Bool) {
        text = field?.stringValue ?? text
        if let title = DateParser.title(text, removing: match) {
            model.capture(title, due: match?.day)
        } else if keepOpen {
            NSSound.beep()
            return
        }
        if keepOpen {
            clear()
            panel.undoManager?.removeAllActions()
        } else {
            close()
        }
    }

    private func clear() {
        ignored = []
        text = ""
        reparse()
    }

    /// The chip's date, said in words for VoiceOver.
    var spokenDate: String? {
        match.map { DateRules.format($0.day.start(in: model.calendar), "EEEE d MMMM", model.calendar) }
    }

    private func reparse() {
        let old = match
        match = DateParser.parse(text, now: model.today, calendar: model.calendar, ignoring: ignored)
        tintPhrase()
        // The words stay put, so say that a date was found (RESEARCH Part 2, 6).
        if let spokenDate, match?.day != old?.day {
            NSAccessibility.post(element: panel as Any, notification: .announcementRequested,
                                 userInfo: [.announcement: "Deadline set to \(spokenDate)", .priority: NSAccessibilityPriorityLevel.high.rawValue])
        }
    }

    /// The date phrase in the accent colour, so you can see which words leave
    /// the title. Drawing only: the field's text has no attributes.
    private func tintPhrase() {
        guard let editor = field?.currentEditor() as? NSTextView, let layout = editor.layoutManager else { return }
        let all = NSRange(location: 0, length: (editor.string as NSString).length)
        layout.removeTemporaryAttribute(.foregroundColor, forCharacterRange: all)
        if let range = match?.range, NSMaxRange(range) <= all.length {
            layout.addTemporaryAttribute(.foregroundColor, value: NSColor.controlAccentColor, forCharacterRange: range)
        }
    }

    /// ⌫ at the start of the field, the chip's x: the words stay in the title.
    func removeDate() {
        guard let match else { return }
        ignored.insert(match.phrase.lowercased())
        reparse()
    }

    /// ⌘V: date phrases in what was pasted are not read (PLAN 6). The pasted
    /// part is what differs between the text before and after.
    func pasted(before: String) {
        let after = (field?.stringValue ?? text) as NSString, old = before as NSString
        var start = 0, end = 0
        while start < min(old.length, after.length), old.character(at: start) == after.character(at: start) { start += 1 }
        while end < min(old.length, after.length) - start,
              old.character(at: old.length - 1 - end) == after.character(at: after.length - 1 - end) { end += 1 }
        let inserted = NSRange(location: start, length: after.length - end - start)
        // ponytail: ignored by wording, so the same words typed later are
        // not read either; per-range tracking if that ever matters.
        for m in DateParser.all(after as String, now: model.today, calendar: model.calendar)
        where NSIntersectionRange(m.range, inserted).length > 0 {
            ignored.insert(m.phrase.lowercased())
        }
        text = after as String
        reparse()
    }

    /// The footer's hints for the current state (RESEARCH Part 1, 3; Part 2, 5).
    var hints: [(keys: [String], label: String)] {
        if text.allSatisfy(\.isWhitespace) { return [(["Esc"], "Close")] }
        let save: [(keys: [String], label: String)] = [(["↩"], "Save"), (["⇧↩"], "Save and add another"), (["Esc"], "Discard")]
        return match == nil ? save : [(["⌘←", "⌫"], "Remove date")] + save
    }

    func windowDidResignKey(_ notification: Notification) {
        close()
    }
}

final class CapturePanel: NSPanel {
    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 640, height: 120),
                   styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView], backing: .buffered, defer: false)
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        // The panel is used while another app is frontmost: it must not hide with Doot.
        hidesOnDeactivate = false
        isFloatingPanel = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        animationBehavior = .none
        isMovableByWindowBackground = false
        isReleasedWhenClosed = false
        // No visible title; VoiceOver reads this (RESEARCH Part 3, 5).
        title = "New Task"
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// No main-window command may fire while the panel is key (RESEARCH Part
    /// 2): no Command key reaches the main menu, so ⌘N or ⌘1 never touch the
    /// hidden main window and ⌘Q does not quit Doot from another app. The
    /// pasteboard and undo keys are sent as actions; ⌃⌘Space opens Emoji &
    /// Symbols; every other Command key goes to the field as a key press, so
    /// its text bindings (⌘← ⌘→ ⌘⌫ ⌘↑ ⌘↓) work and the rest do nothing.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.type == .keyDown, event.modifierFlags.contains(.command) else {
            return super.performKeyEquivalent(with: event)
        }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        let action: String? = switch (flags, Self.key(event)) {
        case ([.command], "x"): "cut:"
        case ([.command], "c"): "copy:"
        case ([.command], "v"): nil
        case ([.command], "a"): "selectAll:"
        case ([.command], "z"): "undo:"
        case ([.command, .shift], "z"): "redo:"
        case ([.command, .control], " "): "orderFrontCharacterPalette:"
        // ⌘⌫ by name: the key binding is for U+007F, and some events carry U+0008.
        case ([.command], "\u{7f}"), ([.command], "\u{8}"): "deleteToBeginningOfLine:"
        default: nil
        }
        if flags == [.command], Self.key(event) == "v", let capture = (delegate as? CaptureController) {
            let before = capture.field?.stringValue ?? ""
            NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: self)
            capture.pasted(before: before)
        } else if let action {
            NSApp.sendAction(Selector(action), to: nil, from: self)
        } else if let editor = firstResponder as? NSTextView {
            editor.interpretKeyEvents([event])
        }
        return true
    }

    /// The key's letter. On a non-Latin input source the characters are not
    /// Latin, so fall back to the key's place on a US keyboard.
    private static func key(_ event: NSEvent) -> String? {
        let chars = event.charactersIgnoringModifiers?.lowercased()
        if let chars, chars.unicodeScalars.allSatisfy(\.isASCII) { return chars }
        return [7: "x", 8: "c", 9: "v", 0: "a", 6: "z", 49: " "][Int(event.keyCode)]
    }
}

/// Canvas frames "Capture, empty", "Capture, filled" and "Capture (date
/// chip)": a status circle and the title field, the chips row (always there,
/// so the panel never changes size), then the key hints under a hairline.
/// The link chip arrives with M5.
struct CaptureView: View {
    @Bindable var capture: CaptureController

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: "circle")
                        .resizable()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(.primary.opacity(0.55))
                        .accessibilityHidden(true)
                    CaptureField(capture: capture)
                        .frame(height: 28)
                }
                HStack(spacing: 8) {
                    if let match = capture.match {
                        DateChip(text: DateParser.chipText(match.day, now: capture.model.today, calendar: capture.model.calendar),
                                 spoken: capture.spokenDate ?? "", remove: capture.removeDate)
                    }
                    Spacer()
                }
                .frame(height: 24)
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 18)
            Divider()
            HStack(spacing: 14) {
                Spacer()
                ForEach(capture.hints, id: \.label) { KeyHint(keys: $0.keys, label: $0.label) }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
        }
        .frame(width: 640)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

/// The date chip (canvas "Capture (date chip)"): calendar, "Fri 11 Dec", x.
/// Content, not glass (RESEARCH Part 3). VoiceOver reads "Deadline, Friday
/// 11 December, remove, button".
struct DateChip: View {
    let text: String
    let spoken: String
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "calendar")
                .font(.system(size: 11))
                .foregroundStyle(.primary.opacity(0.7))
            Text(text)
                .font(.system(size: 12, weight: .medium))
            Button(action: remove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.primary.opacity(0.7))
                    .frame(width: 20, height: 20)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Remove date (⌫ at the start of the title)")
        }
        .padding(.leading, 9).padding(.trailing, 2)
        .frame(height: 24)
        .background(Capsule().fill(Color(red: 120 / 255, green: 120 / 255, blue: 140 / 255).opacity(0.14)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Deadline, \(spoken), remove")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, remove)
    }
}

/// Keys in rounded outlines, then what they do (PLAN 9.1, key hints).
struct KeyHint: View {
    let keys: [String]
    var label: String?

    init(key: String, label: String? = nil) { self.init(keys: [key], label: label) }
    init(keys: [String], label: String? = nil) { (self.keys, self.label) = (keys, label) }

    var body: some View {
        HStack(spacing: 5) {
            ForEach(keys, id: \.self) { key in
                Text(key)
                    .fontWeight(.medium)
                    .padding(.horizontal, 6).padding(.vertical, 1)
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.separator))
            }
            if let label { Text(label) }
        }
        .font(.subheadline)
        // On glass a fixed grey cannot pass both ways: the metadata grey was
        // 2.3:1 in light over a dark window, .secondary 3.1:1 in dark. The
        // primary label colour, slightly softened, is measured in DECISIONS.
        .foregroundStyle(.primary.opacity(0.8))
        .accessibilityElement(children: .combine)
    }
}

/// The title field: an `NSTextField`, so Return, ⇧Return and Esc arrive as
/// commands the panel can tell apart (SwiftUI's `onSubmit` cannot see Shift),
/// and the panel can focus it directly when it opens.
struct CaptureField: NSViewRepresentable {
    @Bindable var capture: CaptureController

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .preferredFont(forTextStyle: .title1)
        field.placeholderString = "New task"
        field.lineBreakMode = .byTruncatingHead
        field.cell?.usesSingleLineMode = true
        field.delegate = context.coordinator
        field.setAccessibilityLabel("New task")
        capture.field = field
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        if field.stringValue != capture.text { field.stringValue = capture.text }
    }

    func makeCoordinator() -> Coordinator { Coordinator(capture: capture) }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        let capture: CaptureController
        init(capture: CaptureController) { self.capture = capture }

        func controlTextDidChange(_ note: Notification) {
            capture.text = (note.object as? NSTextField)?.stringValue ?? ""
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.insertNewline(_:)):
                capture.save(keepOpen: NSApp.currentEvent?.modifierFlags.contains(.shift) == true)
            case #selector(NSResponder.cancelOperation(_:)):
                capture.close()
            // ⌫ at the start of the field removes the date chip (PLAN 7).
            case #selector(NSResponder.deleteBackward(_:))
                where capture.match != nil && textView.selectedRange() == NSRange(location: 0, length: 0):
                capture.removeDate()
            default:
                return false
            }
            return true
        }
    }
}
