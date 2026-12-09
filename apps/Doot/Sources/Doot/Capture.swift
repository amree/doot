import AppKit
import DootCore
import KeyboardShortcuts
import SwiftUI

/// The capture panel (PLAN 7, 8.3): a floating, non-activating panel over any
/// app, built once at launch and shown with no animation. The hotkey toggles
/// it. Return saves and closes, ⇧Return saves and stays, Esc discards; it
/// also discards when it loses key status. Doot is never activated, so the
/// app you were in gets focus back.
@Observable
final class CaptureController: NSObject, NSWindowDelegate {
    var text = ""
    @ObservationIgnored private let model: ListModel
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
        text = ""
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
        text = ""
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
        if let title = CaptureRules.title(field?.stringValue ?? text) {
            model.capture(title)
        } else if keepOpen {
            NSSound.beep()
            return
        }
        if keepOpen {
            text = ""
            panel.undoManager?.removeAllActions()
        } else {
            close()
        }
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
        case ([.command], "v"): "paste:"
        case ([.command], "a"): "selectAll:"
        case ([.command], "z"): "undo:"
        case ([.command, .shift], "z"): "redo:"
        case ([.command, .control], " "): "orderFrontCharacterPalette:"
        // ⌘⌫ by name: the key binding is for U+007F, and some events carry U+0008.
        case ([.command], "\u{7f}"), ([.command], "\u{8}"): "deleteToBeginningOfLine:"
        default: nil
        }
        if let action {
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

/// Canvas frames "Capture, empty" and "Capture, filled": a status circle and
/// the title field, then the key hints under a hairline. The chips row (date,
/// link) arrives with M4 and M5.
struct CaptureView: View {
    @Bindable var capture: CaptureController

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "circle")
                    .resizable()
                    .frame(width: 20, height: 20)
                    .foregroundStyle(.primary.opacity(0.55))
                    .accessibilityHidden(true)
                CaptureField(capture: capture)
                    .frame(height: 28)
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 18)
            Divider()
            HStack(spacing: 14) {
                Spacer()
                KeyHint(key: "↩", label: "Save")
                KeyHint(key: "⇧↩", label: "Save and add another")
                KeyHint(key: "Esc", label: "Discard")
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
        }
        .frame(width: 640)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

/// A key in a rounded outline, then what it does (PLAN 9.1, key hints).
struct KeyHint: View {
    let key: String
    var label: String?

    var body: some View {
        HStack(spacing: 5) {
            Text(key)
                .fontWeight(.medium)
                .padding(.horizontal, 6).padding(.vertical, 1)
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.separator))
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
            default:
                return false
            }
            return true
        }
    }
}
