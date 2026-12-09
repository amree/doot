import AppKit
import DootCore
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
        panel.makeKeyAndOrderFront(nil)
        if let field { panel.makeFirstResponder(field) }
    }

    /// Esc, the hotkey again, losing key status: what was typed is discarded.
    func close() {
        guard isOpen else { return }
        text = ""
        panel.undoManager?.removeAllActions()
        panel.orderOut(nil)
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
    /// 2): the text keys go to the field, every other Command shortcut is
    /// swallowed, so ⌘N or ⌘1 never touch the hidden main window and ⌘Q
    /// does not quit Doot from another app.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.type == .keyDown, event.modifierFlags.contains(.command) else {
            return super.performKeyEquivalent(with: event)
        }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        let action: String? = switch (flags, event.charactersIgnoringModifiers?.lowercased()) {
        case ([.command], "x"): "cut:"
        case ([.command], "c"): "copy:"
        case ([.command], "v"): "paste:"
        case ([.command], "a"): "selectAll:"
        case ([.command], "z"): "undo:"
        case ([.command, .shift], "z"): "redo:"
        default: nil
        }
        if let action { NSApp.sendAction(Selector(action), to: nil, from: self) }
        return true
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
                    .foregroundStyle(.secondary)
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
        // PLAN 9.1's metadata grey, not .secondary: measured on the panel
        // over Finder, .secondary was 3.1:1 in dark (metadata 5.0:1); in light
        // over a dark window it was 4.5:1 (metadata 2.3:1). DECISIONS, M3.
        .foregroundStyle(Color.metadata)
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
