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
    /// Tasks in Recently Deleted.
    public var deletedCount: Int
    /// A confirmation sheet is up (`ListState.pending`): every list, task and
    /// view item is off until it is answered (review trash.md must-fix 1).
    public var confirming: Bool
    /// Where Move (⇧⌘M) would send the targets (`ListState.moveDestination`); nil: nowhere.
    public var moveTo: ViewKind?
    /// The open card is a new task's (⌘N): its draft has its own link chip.
    public var editingNew: Bool
    /// Task > Move Up / Move Down (⌥⌘↑ ⌥⌘↓) have somewhere to go (`ListState.canShift`).
    public var canMoveUp: Bool
    public var canMoveDown: Bool
    /// Every target is planned for today: the item unplans.
    public var planned: Bool
    /// The item's title (`ListState.planTitle`), and whether it acts (not on Done rows).
    public var planTitle: String
    public var canPlan: Bool

    public init(selected: Int = 0, editing: Bool = false, hasOverdue: Bool = false, view: ViewKind = .today,
                popover: Bool = false, hasLink: Bool = false, searching: Bool = false, deletedCount: Int = 0,
                confirming: Bool = false, moveTo: ViewKind? = nil, editingNew: Bool = false, canMoveUp: Bool = false,
                canMoveDown: Bool = false, planned: Bool = false, planTitle: String = "Plan for Today", canPlan: Bool = true) {
        (self.planned, self.planTitle, self.canPlan) = (planned, planTitle, canPlan)
        self.editingNew = editingNew
        (self.canMoveUp, self.canMoveDown) = (canMoveUp, canMoveDown)
        (self.selected, self.editing, self.hasOverdue, self.view, self.popover, self.hasLink, self.searching, self.deletedCount,
         self.confirming, self.moveTo) = (selected, editing, hasOverdue, view, popover, hasLink, searching, deletedCount,
                                          confirming, moveTo)
    }

    /// Task > Move to Anytime / Move to Inbox (⇧⌘M): one item that toggles,
    /// named for where it sends the targets; off where it means nothing.
    public var moveTitle: String { "Move to \((moveTo ?? (view == .anytime ? .inbox : .anytime)).title)" }
    public var moveEnabled: Bool { moveTo != nil && !popover && !confirming }

    /// Task > Edit Link… (⌘L, ⌃L): the open card (a ⌘N card's draft too,
    /// its link pill) or one selected row, as the date's items otherwise
    /// (off under a popover, in Recently Deleted, under a sheet; on during a search).
    public var linkEnabled: Bool {
        (editing || selected == 1) && !popover && !inRecentlyDeleted && !confirming
    }

    /// File > New Task, the View menu's views and Next/Previous View.
    public var newTaskEnabled: Bool { !confirming }
    public var viewsEnabled: Bool { !confirming }

    /// Recently Deleted is shown: its rows are read only.
    public var inRecentlyDeleted: Bool { view == .deleted }

    /// The View menu's check: the view shown, none during a search.
    public func isChecked(_ kind: ViewKind) -> Bool { view == kind && (!searching || Search.keepsViewSelected(view)) }
    /// Edit > Find > Search (⌘F): off under the date popover, like Delete.
    public var searchEnabled: Bool { !popover && !confirming }

    /// The Task menu (Mark as…, Set Date, Plan for Today, Due Tomorrow, Clear
    /// Date): on for a selection or an open card. Off while the date popover
    /// is open, so its field keeps its keys (review M2, should-fix 7).
    /// Off in Recently Deleted: a deleted task is read only until recovered.
    public var taskItemsEnabled: Bool { (selected > 0 || editing) && !popover && !inRecentlyDeleted && !confirming }
    /// Edit > Delete (⌘⌫), which is Recover in Recently Deleted (Finder's
    /// Put Back has ⌘⌫ in the Trash). Off under the popover: ⌘⌫ there deletes
    /// to the start of the field's line, not the task. A card's fields take
    /// ⌘⌫ before the menu (`CaptureKeys.fieldOwns`).
    public var deleteEnabled: Bool { selected > 0 && !popover && !confirming }
    public var deleteTitle: String { inRecentlyDeleted ? "Recover" : "Delete" }
    /// Edit > Delete Immediately… (⌥⌘⌫, Finder's): Recently Deleted only.
    public var deleteImmediatelyEnabled: Bool { inRecentlyDeleted && selected > 0 && !popover && !confirming }
    /// Edit > Empty Recently Deleted… (⇧⌘⌫, Finder's Empty Trash): from any
    /// view, when there is something to empty.
    public var emptyEnabled: Bool { deletedCount > 0 && !popover && !confirming }
    public var rescheduleEnabled: Bool { hasOverdue && !popover && !confirming }
    /// File > Open Task: one row selected and no card open.
    public var openEnabled: Bool { selected == 1 && !editing && !inRecentlyDeleted && !confirming }
    /// File > Open Link (⌘O): the target has a link (PLAN 8.6).
    public var openLinkEnabled: Bool { hasLink && !popover && !confirming }
    /// Edit > Copy Link (⌥⌘C): the target has a link.
    public var copyLinkEnabled: Bool { hasLink && !popover && !confirming }

    /// Task > Plan for Today (⌘T): a toggle, off on Done rows.
    public var planEnabled: Bool { taskItemsEnabled && canPlan }

    /// Task > Move Up / Move Down: off under a popover or a sheet too.
    public var moveUpEnabled: Bool { canMoveUp && !popover && !confirming }
    public var moveDownEnabled: Bool { canMoveDown && !popover && !confirming }

    /// File > Close Task (⌘↩).
    /// Off under a popover: ⌘↩ in its field must not close the card below.
    public var closeEnabled: Bool { editing && !popover && !confirming }
}
