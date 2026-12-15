import AppKit
import DootCore
import SwiftUI
import UniformTypeIdentifiers

/// A row's drag, started in AppKit (real drags, 2026-12-15): a clear view
/// over the row that, on a press, waits to see whether it becomes a drag or
/// a click. A drag (a few points in any direction, up and down too) starts
/// an `NSDraggingSession` carrying the rows (`TaskDrag`, Doot's own type)
/// with the full-size card under the pointer at the grab point. A click is
/// handed, unchanged, to what is under this view (the row's buttons, the
/// list's selection and double-click), so clicking behaves as before.
struct RowDragSource: NSViewRepresentable {
    /// At the drag's start: the rows it carries and the card to draw.
    let start: () -> (Set<UUID>, DragCard)
    /// When the pointer, mid-drag, is over no row: the reordering line goes.
    let offRows: () -> Void
    /// When the drag ends, dropped or not.
    let ended: () -> Void

    func makeNSView(context: Context) -> RowDragSourceView { RowDragSourceView() }

    func updateNSView(_ view: RowDragSourceView, context: Context) {
        (view.start, view.offRows, view.ended) = (start, offRows, ended)
    }
}

final class RowDragSourceView: NSView, NSDraggingSource {
    var start: () -> (Set<UUID>, DragCard) = { ([], DragCard(status: .todo, title: "", count: 0)) }
    var offRows: () -> Void = {}
    var ended: () -> Void = {}
    /// How far the pointer must move before a press is a drag.
    static let threshold: CGFloat = 4
    /// Every row's view, for the app's press monitor (`pressBegan`).
    private static let all = NSHashTable<RowDragSourceView>.weakObjects()

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { Self.all.add(self) } else { Self.all.remove(self) }
    }

    /// Never takes a click itself: the press monitor decides before anything does.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// The app's press monitor (AppDelegate), before the press is sent
    /// anywhere: over a row, wait to see whether it is a drag or a click. A
    /// drag starts here and the press goes no further (nil); a click is put
    /// back as it was (the release first), so the row's buttons, the list's
    /// selection and double-click behave as before.
    static func pressBegan(_ event: NSEvent) -> NSEvent? {
        guard event.type == .leftMouseDown, event.clickCount == 1, let window = event.window,
              let view = row(at: event.locationInWindow, in: window)
        else { return event }
        let origin = event.locationInWindow
        // Looks at the next event without taking it: a release stays queued
        // for the list (a re-posted release broke the next ⌘-click).
        while let next = window.nextEvent(matching: [.leftMouseDragged, .leftMouseUp], until: .distantFuture,
                                          inMode: .eventTracking, dequeue: false) {
            if next.type == .leftMouseUp { return event }
            _ = window.nextEvent(matching: .leftMouseDragged)
            let p = next.locationInWindow
            if hypot(p.x - origin.x, p.y - origin.y) >= threshold {
                view.beginDrag(pressedAt: origin, event: next)
                return nil
            }
        }
        return event
    }

    /// The row's view under a point in the window, if any.
    private static func row(at point: NSPoint, in window: NSWindow) -> RowDragSourceView? {
        all.allObjects.first { v in
            v.window === window && !v.isHiddenOrHasHiddenAncestor && v.bounds.contains(v.convert(point, from: nil))
        }
    }

    fileprivate func beginDrag(pressedAt origin: NSPoint, event: NSEvent) {
        let (ids, card) = start()
        guard !ids.isEmpty else { return }
        let item = NSPasteboardItem()
        if let data = try? JSONEncoder().encode(DragPayload(ids: Array(ids))) {
            item.setData(data, forType: NSPasteboard.PasteboardType(UTType.dootTasks.identifier))
        }
        let renderer = ImageRenderer(content: card.environment(\.colorScheme, effectiveAppearance.isDark ? .dark : .light))
        renderer.scale = window?.backingScaleFactor ?? 2
        guard let image = renderer.nsImage else { return }
        // The card's leading edge just left of the pointer, its middle at the pointer.
        let at = convert(origin, from: nil)
        let frame = NSRect(x: at.x - 24, y: at.y - image.size.height / 2, width: image.size.width, height: image.size.height)
        let dragging = NSDraggingItem(pasteboardWriter: item)
        dragging.setDraggingFrame(frame, contents: image)
        let session = beginDraggingSession(with: [dragging], event: event, source: self)
        session.draggingFormation = .none
        session.animatesToStartingPositionsOnCancelOrFail = true
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .withinApplication ? .move : []
    }

    /// SwiftUI misses a row's exit when the pointer leaves the list quickly
    /// (a line stayed while over the sidebar, real drags 2026-12-15).
    func draggingSession(_ session: NSDraggingSession, movedTo screenPoint: NSPoint) {
        guard let window, Self.row(at: window.convertPoint(fromScreen: screenPoint), in: window) == nil else { return }
        offRows()
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        ended()
    }

    override var isFlipped: Bool { true }
}

/// The JSON `TaskDrag`'s CodableRepresentation reads.
private struct DragPayload: Codable { let ids: [UUID] }

private extension NSAppearance {
    var isDark: Bool { bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
}
