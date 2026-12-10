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
/// The text, the date chip, the hints and what Return saves are
/// `CaptureDraft`'s (DootCore). This class is the panel around it: showing,
/// hiding, the field, tinting the phrase, the VoiceOver announcement.
@Observable
final class CaptureController: NSObject, NSWindowDelegate {
    private(set) var draft: CaptureDraft
    var text: String {
        get { draft.text }
        set { edit { $0.setText(newValue) } }
    }
    /// The date phrase the capture will save as its due day.
    var match: DateParser.Match? { draft.match }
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
        draft = CaptureDraft(today: model.today, calendar: model.calendar)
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
        var decision = CaptureDraft.Save.beep
        edit { decision = $0.save(keepOpen: keepOpen) }
        switch decision {
        case .save(let title, let due, let close):
            model.capture(title, due: due)
            if close { self.close() } else { panel.undoManager?.removeAllActions() }
        case .close: close()
        case .beep: NSSound.beep()
        }
    }

    private func clear() {
        edit { $0.clear() }
    }

    /// The chip's date, said in words for VoiceOver.
    var spokenDate: String? { draft.spokenDate }

    /// Every change to the draft: with the model's "today" and calendar (drive
    /// and a day change move them), then the tint and the announcement.
    private func edit(_ change: (inout CaptureDraft) -> Void) {
        draft.today = model.today
        draft.calendar = model.calendar
        change(&draft)
        tintPhrase()
        if let announcement = draft.announcement {
            NSAccessibility.post(element: panel as Any, notification: .announcementRequested,
                                 userInfo: [.announcement: announcement, .priority: NSAccessibilityPriorityLevel.high.rawValue])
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
        edit { $0.removeDate() }
    }

    /// ⌘V: date phrases in what was pasted are not read (PLAN 6).
    func pasted(before: String) {
        let after = field?.stringValue ?? text
        edit { $0.paste(before: before, after: after) }
    }

    /// The footer's hints for the current state (RESEARCH Part 1, 3; Part 2, 5).
    var hints: [CaptureDraft.Hint] { draft.hints }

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
    /// 2): no Command key reaches the main menu. Which key does what is
    /// `CaptureKeys`'s; here they are carried out.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let flags = event.modifierFlags
        guard event.type == .keyDown,
              let action = CaptureKeys.action(command: flags.contains(.command), shift: flags.contains(.shift),
                                              option: flags.contains(.option), control: flags.contains(.control),
                                              characters: event.charactersIgnoringModifiers, keyCode: event.keyCode)
        else { return super.performKeyEquivalent(with: event) }
        switch action {
        case .paste:
            guard let capture = delegate as? CaptureController else { break }
            let before = capture.field?.stringValue ?? ""
            NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: self)
            capture.pasted(before: before)
        case .send(let selector):
            NSApp.sendAction(Selector(selector), to: nil, from: self)
        case .toField:
            (firstResponder as? NSTextView)?.interpretKeyEvents([event])
        }
        return true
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
                    if let chip = capture.draft.chipText {
                        DateChip(text: chip, spoken: capture.spokenDate ?? "", remove: capture.removeDate)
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
