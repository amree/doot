import Foundation

/// What the menus need to know to enable their items. The window publishes
/// it with `focusedSceneValue` (RESEARCH Part 2, 7); the menu items read the
/// flags below.
public struct MenuState: Equatable, Sendable {
    public var selected: Int
    public var editing: Bool
    public var hasOverdue: Bool
    public var view: ViewKind
    public var popover: Bool
    /// The open card or a selected row has a link.
    public var hasLink: Bool
    /// Search results are showing: no view is checked in the View menu.
    public var searching: Bool

    public init(selected: Int = 0, editing: Bool = false, hasOverdue: Bool = false, view: ViewKind = .today,
                popover: Bool = false, hasLink: Bool = false, searching: Bool = false) {
        (self.selected, self.editing, self.hasOverdue, self.view, self.popover, self.hasLink, self.searching) =
            (selected, editing, hasOverdue, view, popover, hasLink, searching)
    }

    /// The View menu's check: the view shown, none during a search.
    public func isChecked(_ kind: ViewKind) -> Bool { view == kind && !searching }
    /// Edit > Find > Search (⌘F): off under the date popover, like Delete.
    public var searchEnabled: Bool { !popover }

    /// The Task menu (Mark as…, Set Date, Due Today, Due Tomorrow, Clear
    /// Date): on for a selection or an open card. Off while the date popover
    /// is open, so its field keeps its keys (review M2, should-fix 7).
    public var taskItemsEnabled: Bool { (selected > 0 || editing) && !popover }
    /// Edit > Delete (⌘⌫). Off under the popover: ⌘⌫ there deletes to the
    /// start of the field's line, not the task.
    public var deleteEnabled: Bool { selected > 0 && !popover }
    public var rescheduleEnabled: Bool { hasOverdue && !popover }
    /// File > Open Task: one row selected and no card open.
    public var openEnabled: Bool { selected == 1 && !editing }
    /// File > Open Link (⌘O): the target has a link (PLAN 8.6).
    public var openLinkEnabled: Bool { hasLink && !popover }
    /// File > Close Task (⌘↩).
    public var closeEnabled: Bool { editing }
}
