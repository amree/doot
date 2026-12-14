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
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self))
    }

    override func mouseEntered(with event: NSEvent) {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, let window = self.window, !self.text.isEmpty else { return }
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

    private func dismiss() {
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

    private init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.contentView = host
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
    /// The menu item's key equivalent for this chord.
    var shortcut: KeyboardShortcut {
        let key: KeyEquivalent = switch self.key {
        case "space": .space
        case "delete": .delete
        case "up": .upArrow
        case "down": .downArrow
        case "return": .return
        default: KeyEquivalent(Character(self.key))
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
    func menuKey(_ command: ShortcutMap.Command) -> some View {
        keyboardShortcut(ShortcutMap.primary(command).map { ShortcutMap.Chord($0).shortcut })
    }
}
