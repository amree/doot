import AppKit
import DootCore
import SwiftUI

/// Linear-style hover tooltips (user request 2026-12-15): after a short
/// pause over a control, a small dark label with the action's name and its
/// keys as keycaps (the footer hints' style), just under the control; gone
/// on leaving it, a click, a key or a scroll. Drawn in its own small window,
/// so a List row never clips it and it works over the capture panel. The
/// keys come from `ShortcutMap` (`ShortcutMap.keys(_:in:)`). VoiceOver is
/// unaffected: the controls' labels already name the action.
extension View {
    func keyTooltip(_ text: String, keys: [String] = []) -> some View {
        background(TooltipTracker(text: text, keys: keys))
            // What the system's help tag said, for VoiceOver.
            .accessibilityHint(keys.isEmpty ? text : "\(text), \(keys.joined(separator: " or "))")
    }

    /// A command's tooltip with the keys that work in `place`.
    func keyTooltip(_ text: String, _ command: ShortcutMap.Command, in place: ShortcutMap.Place) -> some View {
        keyTooltip(text, keys: ShortcutMap.keys(command, in: place))
    }
}

private struct TooltipTracker: NSViewRepresentable {
    let text: String
    let keys: [String]

    func makeNSView(context: Context) -> TooltipTrackingView { TooltipTrackingView() }

    func updateNSView(_ view: TooltipTrackingView, context: Context) {
        (view.text, view.keys) = (text, keys)
    }
}

/// Watches the mouse over the control it sits behind; never takes a click.
final class TooltipTrackingView: NSView {
    var text = ""
    var keys: [String] = []
    private var pending: DispatchWorkItem?

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        // Always in the capture panel (it is key while another app is in
        // front); elsewhere only in the key window, as the system's tags.
        let active: NSTrackingArea.Options = window is CapturePanel ? .activeAlways : .activeInKeyWindow
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, active, .inVisibleRect], owner: self))
    }

    override func mouseEntered(with event: NSEvent) {
        pending?.cancel()
        Tooltip.shared.watchForCancel(owner: self)
        let work = DispatchWorkItem { [weak self] in
            guard let self, let window = self.window, window.isVisible, !self.text.isEmpty,
                  // Still over it when the pause ends.
                  self.bounds.contains(self.convert(window.mouseLocationOutsideOfEventStream, from: nil))
            else { return }
            Tooltip.shared.show(text: self.text, keys: self.keys, under: window.convertToScreen(self.convert(self.bounds, to: nil)),
                                owner: self)
        }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Tooltip.delay, execute: work)
    }

    override func mouseExited(with event: NSEvent) { dismiss() }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { dismiss() }
    }

    func dismiss() {
        pending?.cancel()
        pending = nil
        Tooltip.shared.hide(owner: self)
    }
}

/// The one tooltip window.
@MainActor
final class Tooltip {
    static let shared = Tooltip()
    /// The pause before it shows (Linear's is quick; the system's is ~1.5 s).
    static let delay: TimeInterval = 0.4

    private let panel: NSPanel
    private let host = NSHostingView(rootView: TooltipContent(text: "", keys: []))
    private weak var owner: NSView?
    private var monitor: Any?
    /// A pending tooltip: a click, key or scroll before it shows cancels it.
    private weak var waiting: TooltipTrackingView?
    private var cancelMonitor: Any?

    /// Hidden when a window stops being key or the app stops being active.
    private var observers: [NSObjectProtocol] = []

    func watchForCancel(owner: TooltipTrackingView) {
        waiting = owner
        if cancelMonitor == nil {
            cancelMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown, .scrollWheel]) {
                [weak self] event in
                self?.waiting?.dismiss()
                self?.hide(owner: nil)
                return event
            }
        }
    }

    private init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.contentView = host
        for name in [NSWindow.didResignKeyNotification, NSWindow.willCloseNotification, NSApplication.didResignActiveNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.waiting?.dismiss()
                    self?.hide(owner: nil)
                }
            })
        }
    }

    func show(text: String, keys: [String], under rect: NSRect, owner: NSView) {
        self.owner = owner
        host.rootView = TooltipContent(text: text, keys: keys)
        let size = host.fittingSize
        var origin = NSPoint(x: rect.minX, y: rect.minY - 6 - size.height)
        if let screen = owner.window?.screen?.visibleFrame {
            origin.x = min(max(origin.x, screen.minX + 4), screen.maxX - size.width - 4)
            if origin.y < screen.minY { origin.y = rect.maxY + 6 }
        }
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.orderFront(nil)
        if monitor == nil {
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown, .scrollWheel]) { [weak self] event in
                self?.hide(owner: nil)
                return event
            }
        }
    }

    /// Hides it if `owner` showed it (nil: whoever did).
    func hide(owner: NSView?) {
        guard owner == nil || owner === self.owner else { return }
        panel.orderOut(nil)
        self.owner = nil
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}

/// The tooltip itself: the action, then its keys as the footer's keycaps.
private struct TooltipContent: View {
    let text: String
    let keys: [String]

    var body: some View {
        HStack(spacing: 8) {
            Text(text)
            if !keys.isEmpty { KeyHint(keys: keys) }
        }
        .font(.subheadline)
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color(white: 0.16)))
        .environment(\.colorScheme, .dark)
        .fixedSize()
    }
}

extension ShortcutMap.Chord {
    /// The menu item's key equivalent for this chord; nil for a key that is
    /// not one character (a word the table spells out).
    var shortcut: KeyboardShortcut? {
        let key: KeyEquivalent
        switch self.key {
        case "space": key = .space
        case "delete": key = .delete
        case "up": key = .upArrow
        case "down": key = .downArrow
        case "return": key = .return
        default:
            guard self.key.count == 1, let c = self.key.first else { return nil }
            key = KeyEquivalent(c)
        }
        var mods: EventModifiers = []
        if command { mods.insert(.command) }
        if shift { mods.insert(.shift) }
        if option { mods.insert(.option) }
        if control { mods.insert(.control) }
        return KeyboardShortcut(key, modifiers: mods)
    }
}

extension View {
    /// A context-menu item showing its command's primary key on the right,
    /// as the main menus do (from `ShortcutMap`). In a context menu the key
    /// acts only while that menu is open.
    /// The main menu's chord only (`ShortcutMap.menuKey`): a bare list key
    /// is never a key equivalent, so a text field always gets its letters
    /// (DEVELOPMENT invariant; coordinator decision 2026-12-15).
    func menuKey(_ command: ShortcutMap.Command) -> some View {
        keyboardShortcut(ShortcutMap.menuKey(command).flatMap { ShortcutMap.Chord($0).shortcut })
    }
}
