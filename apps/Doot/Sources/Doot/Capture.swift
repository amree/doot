import AppKit
import DootCore
import KeyboardShortcuts
import SwiftUI

/// The capture panel (PLAN 7, 8.3): a floating, non-activating panel over any
/// app, built once at launch and shown with no animation. The hotkey toggles
/// it. Return or ⌘↩ saves and closes, ⇧Return saves and stays, Esc
/// discards. Losing key status only hides it: the text is there at the next
/// open (Linear touch 5). Doot is never activated, so the app you were in
/// gets focus back.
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
    /// The note, while its area is open.
    @ObservationIgnored weak var noteView: NSTextView?
    /// Where the panel's top-left corner was put: the panel grows downward
    /// when the note opens, so its top edge stays where the eye is.
    @ObservationIgnored private var topLeft: NSPoint?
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

    /// Shows the panel with the draft as it was left: empty after a save
    /// or Esc, the typed text after the panel lost key status.
    func open() {
        edit { _ in }
        detectClipboardLink()
        // Centred, top edge in the upper third of the screen with the pointer.
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        if let area = screen?.visibleFrame {
            let size = panel.frame.size
            let point = NSPoint(x: area.midX - size.width / 2, y: area.maxY - area.height * 0.22)
            topLeft = point
            panel.setFrameTopLeftPoint(point)
        }
        // Ordering any window front unhides a hidden app, and the main window
        // came up over the app you were in. The unhide lands a moment later
        // (didUnhide), where those windows are put away again.
        rehideOnClose = NSApp.isHidden
        panel.makeKeyAndOrderFront(nil)
        if draft.noteFocused, let noteView {
            panel.makeFirstResponder(noteView)
        } else if let field {
            panel.makeFirstResponder(field)
            // Text kept from last time: cursor at its end, not all selected,
            // so the next key adds to it rather than replacing it.
            let end = (field.stringValue as NSString).length
            (field.currentEditor() as? NSTextView)?.setSelectedRange(NSRange(location: end, length: 0))
        }
    }

    /// Esc, the hotkey again: what was typed is discarded.
    func close() {
        guard isOpen else { return }
        clear()
        hide()
    }

    /// Losing key status (a click in another app): hidden, the draft kept.
    private func hide() {
        guard isOpen else { return }
        pill = nil
        panel.undoManager?.removeAllActions()
        panel.orderOut(nil)
        rehide()
    }

    /// "Link on clipboard: press ⌘V": asks whether the clipboard holds a web
    /// link without reading it (`detectPatterns`, no privacy alert per
    /// NSPasteboard.h; a person checks it, RELEASE). Never in drive mode.
    private func detectClipboardLink() {
        #if DEBUG
        if Self.fakeClipboardLink != nil { return edit { $0.clipboardHasLink = Self.fakeClipboardLink! } }
        #endif
        edit { $0.clipboardHasLink = false }
        Task { [weak self] in
            let found = (try? await NSPasteboard.general.detectedPatterns(for: [\.probableWebURL]))?.contains(\.probableWebURL) == true
            self?.edit { $0.clipboardHasLink = found }
        }
    }

    #if DEBUG
    /// Drive's `clipboard link` / `clipboard none`; when set, the pasteboard is not asked.
    static var fakeClipboardLink: Bool?
    #endif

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
        let pending = draft.link?.fetch
        edit { decision = $0.save(keepOpen: keepOpen) }
        switch decision {
        case .save(let title, let due, let url, let note, let close, let status, _):
            model.capture(title, due: due, url: url, note: note, status: status, pending: pending)
            if close { self.close() } else {
                panel.undoManager?.removeAllActions()
                // From the note (⇧⌘↩): the note area closed; the title takes the keys.
                if let field, panel.firstResponder !== field.currentEditor() { panel.makeFirstResponder(field) }
            }
        case .close: close()
        case .beep:
            // A note with no title: nothing saved, nothing lost; the title takes the keys.
            NSSound.beep()
            if draft.noteFocused { backToTitle() }
        }
    }

    /// Tab or ↓ in the title: the note area opens and takes the keys; ↓
    /// puts the cursor at its start.
    func openNote(atStart: Bool = false) {
        edit { $0.openNote() }
        DispatchQueue.main.async { [weak self] in
            guard let self, let noteView = self.noteView else { return }
            self.panel.makeFirstResponder(noteView)
            if atStart {
                noteView.setSelectedRange(NSRange(location: 0, length: 0))
                noteView.scrollRangeToVisible(noteView.selectedRange())
            }
        }
    }

    /// ⇧Tab or ↑ on the first line in the note, or ⌫ in an empty one: back to the title; an empty
    /// note closes its area.
    func backToTitle() {
        edit { $0.leaveNote() }
        guard let field else { return }
        panel.makeFirstResponder(field)
        let end = (field.stringValue as NSString).length
        (field.currentEditor() as? NSTextView)?.setSelectedRange(NSRange(location: end, length: 0))
    }

    /// The note's reports.
    var noteActions: DraftNoteActions {
        DraftNoteActions(
            text: { [weak self] t in self?.edit { $0.setNote(t) } },
            backToTitle: { [weak self] in self?.backToTitle() },
            cancel: { [weak self] in self?.close() },
            submit: { [weak self] in self?.save(keepOpen: $0) },
            focus: { [weak self] f in if f { self?.edit { $0.noteFocused = true } } })
    }

    func windowDidResize(_ notification: Notification) {
        if let topLeft, isOpen { panel.setFrameTopLeftPoint(topLeft) }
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
        draft.fetchEnabled = Links.fetchEnabled
        change(&draft)
        if let announcement = draft.announcement {
            NSAccessibility.post(element: panel as Any, notification: .announcementRequested,
                                 userInfo: [.announcement: announcement, .priority: NSAccessibilityPriorityLevel.high.rawValue])
            draft.announced()
        }
    }


    /// The pill whose popover is open, if any (the panel's own; the window's
    /// are `ListState`'s).
    var pill: DraftPill?

    /// A pill clicked, or ⌃L for the link.
    func openPill(_ p: DraftPill) { pill = p }

    func pillShown(_ p: DraftPill) -> Binding<Bool> {
        Binding(get: { [weak self] in self?.pill == p }, set: { [weak self] in if !$0, self?.pill == p { self?.closePill(refocus: false) } })
    }

    /// The popover closed. By its own Return, pick or Esc the panel takes
    /// the keys back; by a click elsewhere it hides, as losing key does.
    func closePill(refocus: Bool) {
        pill = nil
        DispatchQueue.main.async { [weak self] in
            guard let self, self.isOpen else { return }
            if refocus {
                self.panel.makeKey()
                if let field = self.field { self.panel.makeFirstResponder(field) }
            } else if !self.panel.isKeyWindow {
                self.hide()
            }
        }
    }

    /// After a press in the panel: the title takes the keys back if no pill
    /// popover is open and neither the title nor the note has them.
    func refocusIfIdle() {
        guard isOpen, pill == nil, !(panel.firstResponder is NSTextView) else { return }
        // The field that had the keys: the note if it had them.
        if draft.noteOpen, draft.noteFocused, let noteView {
            panel.makeFirstResponder(noteView)
        } else if let field {
            panel.makeFirstResponder(field)
        }
    }

    /// A pick in the status or date popover: on the draft, then close it.
    func pick(_ change: (inout CaptureDraft) -> Void) {
        edit(change)
        closePill(refocus: true)
    }

    /// The link popover's save: the draft's link (its title by the paste rule).
    func setLink(_ url: URL?) {
        var request: CaptureDraft.FetchRequest?
        edit { request = $0.setLink(url) }
        Links.start(request, then: fetched)
        closePill(refocus: true)
    }

    /// The date chip's x: the words stay in the title.
    func removeDate() { edit { $0.removeDate() } }
    /// The link chip's x: the title stays.
    func removeLink() { edit { $0.removeLink() } }
    func dismissAdded() { edit { $0.dismissAdded() } }

    /// Typing; a link typed and followed by a space may start a fetch.
    func typed(_ text: String) {
        var request: CaptureDraft.FetchRequest?
        edit { request = $0.setText(text) }
        Links.start(request, then: fetched)
    }

    /// A paste: date phrases in it are not read (PLAN 6); a link becomes the chip.
    func pasted(before: String, after: String, clipboardTitle: String?) {
        var request: CaptureDraft.FetchRequest?
        edit { request = $0.paste(before: before, after: after, clipboardTitle: clipboardTitle) }
        Links.start(request, then: fetched)
    }

    /// A fetch came back: the draft takes it if it still waits for it (even
    /// hidden), else a task saved from it meanwhile is renamed.
    private func fetched(_ request: CaptureDraft.FetchRequest, _ result: LinkFetch?) {
        var taken = false
        edit { taken = $0.fetched(request, result) }
        if !taken { model.linkFetched(request, result) }
    }

    /// The title field's reports (the same field as the ⌘N card's).
    var fieldActions: DraftFieldActions {
        DraftFieldActions(
            text: { [weak self] in self?.typed($0) },
            paste: { [weak self] in self?.pasted(before: $0, after: $1, clipboardTitle: $2) },
            submit: { [weak self] in self?.save(keepOpen: $0) },
            cancel: { [weak self] in self?.close() },
            removeChip: { [weak self] in self?.edit { $0.removeLastChip() } },
            toNote: { [weak self] in self?.openNote(atStart: $0) })
    }

    /// The footer's hints for the current state (RESEARCH Part 1, 3; Part 2, 5).
    var hints: [CaptureDraft.Hint] { draft.hints }

    func windowDidResignKey(_ notification: Notification) {
        // A pill's popover took the keys: the panel stays.
        guard pill == nil else { return }
        hide()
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
            // The field sees the ⌘V and marks what came in (DraftField).
            NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: self)
        case .save:
            (delegate as? CaptureController)?.save(keepOpen: false)
        case .saveAndAddAnother:
            (delegate as? CaptureController)?.save(keepOpen: true)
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
struct CaptureView: View {
    @Bindable var capture: CaptureController
    @State private var titleX: CGFloat = 30

    var body: some View {
        VStack(spacing: 0) {
            DraftStack(rhythm: .panel) {
                HStack(spacing: 10) {
                    Image(systemName: "circle")
                        .resizable()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(.primary.opacity(0.55))
                        .accessibilityHidden(true)
                    DraftField(draft: capture.draft, font: .preferredFont(forTextStyle: .title1), actions: capture.fieldActions,
                               made: { capture.field = $0 })
                        .frame(height: 28)
                        .draftTitleX($titleX)
                }
            } note: {
                // Canvas "Capture, note open": under the title, hidden until Tab.
                if capture.draft.noteOpen {
                    DraftNote(text: capture.draft.note, font: .systemFont(ofSize: 15), color: .labelColor.withAlphaComponent(0.8),
                              actions: capture.noteActions,
                              made: { capture.noteView = $0 })
                        .padding(.leading, titleX)
                }
            } chips: {
                // At the title's text, as in both cards (review trash.md should-fix 3;
                // the canvas Capture frames put them under the circle: DECISIONS).
                DraftPills(draft: capture.draft,
                           tips: [.status: ("Status", []), .date: ("Date, or type one like “fri”", []),
                                  .link: ("Link, or paste one", ShortcutMap.keys(.editLink, in: .panel))],
                           open: { capture.openPill($0) }, shown: { capture.pillShown($0) },
                           removeDate: capture.removeDate, removeLink: capture.removeLink,
                           statusPopover: {
                               StatusPopover(current: [capture.draft.status], pick: { s in capture.pick { $0.setStatus(s) } },
                                             close: { capture.closePill(refocus: true) })
                           },
                           datePopover: {
                               DatePopover(due: capture.draft.pillDue?.start(in: capture.model.calendar), today: capture.model.today,
                                           calendar: capture.model.calendar,
                                           pick: { d in capture.pick { $0.setDate(d.map { CalendarDay($0, calendar: capture.model.calendar) }) } },
                                           close: { capture.closePill(refocus: true) })
                           },
                           linkPopover: {
                               LinkPopover(current: capture.draft.link?.url, title: capture.draft.text, offersTitle: false,
                                           save: { url, _ in capture.setLink(url) }, close: { capture.closePill(refocus: true) })
                           })
                    .frame(height: 24)
                    .padding(.leading, titleX)
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 18)
            Divider()
            DraftHints(draft: capture.draft, dismissAdded: capture.dismissAdded)
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
        }
        .frame(width: 640)
        // A press on the panel's own space (or a pill) never leaves it: the
        // panel closes only by Esc, a save, the hotkey or losing key. If no
        // popover opened and no field has the keys, the title takes them back.
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 0).onEnded { _ in
            DispatchQueue.main.async { capture.refocusIfIdle() }
        })
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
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
