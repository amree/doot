import AppKit
import DootCore
import KeyboardShortcuts
import SwiftData
import SwiftUI

extension ListModel {
    /// The main window's model. One window, so the menu commands use it directly.
    static let main = ListModel(context: Store.container.mainContext)
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Built once at launch, so the hotkey shows it at once (RESEARCH Part 1, 3).
    private var capture: CaptureController!

    func applicationWillFinishLaunching(_ notification: Notification) {
        // No "New Tab" items, so ⌘T stays free for Plan for Today (M2; 1.1).
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // The unbundled `make run` binary starts as a background process with
        // no Dock icon or menu bar. A no-op inside the real .app.
        NSApp.setActivationPolicy(.regular)
        // A press anywhere clears a reordering line a cancelled drag left
        // behind; over a task row it may start a drag (`RowDragSourceView`).
        NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { event in
            if ListModel.main.dropLine != nil { ListModel.main.dropLine = nil }
            return RowDragSourceView.pressBegan(event)
        }
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if self.pillPopoverTookChord(event) { return nil }
            if Self.textFieldTookDelete(event) { return nil }
            if Self.commandKSearched(event) { return nil }
            if self.controlLEditsLink(event) { return nil }
            if event.modifierFlags.contains(.command) {
                MenuState.refreshMainMenu()
                // A menu chord cancels a waiting G (Linear's G sequences).
                ListModel.main.keys.cancelPrefix()
            }
            return event
        }
        capture = CaptureController(model: .main)
        capture.registerHotkey()
        // Drive scripts start in the system's appearance whatever was stored
        // (they force one with `appearance`), so a stored Dark never changes them.
        #if DEBUG
        if !CommandLine.arguments.contains("--drive") { Appearance.stored.apply() }
        #else
        Appearance.stored.apply()
        #endif
        #if DEBUG
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--snapshots"), i + 1 < args.count {
            Snapshots.run(to: URL(fileURLWithPath: args[i + 1]))
            exit(0)
        }
        if let i = args.firstIndex(of: "--drive"), i + 1 < args.count {
            // Drive pins the clock first, then re-reads it (and purges) itself.
            Drive.start(script: args[i + 1], model: .main, capture: capture)
            return
        }
        #endif
        // Purges what has been in Recently Deleted for 30 days (and on each new day).
        ListModel.main.purgeIfNewDay()
        DockIcon.start(.main)
        DueAlerts.shared.start(.main)
    }

    /// A text field with the keys (a card's title or note, the search
    /// field, the date popover's field, the panel) owns ⌘⌫ and its ⇧ and ⌥
    /// forms (`CaptureKeys.fieldOwns`): handled here, before the menus can
    /// turn it into Delete Task. Delete Task by keyboard is the list's only
    /// (user report 2026-12-10). Every editable text view, the shortcut
    /// recorder in Settings too (there ⌘⌫ is not a shortcut anyone records
    /// over a text edit).
    static func textFieldTookDelete(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags
        guard CaptureKeys.fieldOwns(command: flags.contains(.command), characters: event.charactersIgnoringModifiers,
                                    keyCode: event.keyCode),
              let text = NSApp.keyWindow?.firstResponder as? NSTextView, text.isEditable
        else { return false }
        // Plain ⌘⌫ by name, as the panel sends it (some events carry U+0008,
        // which no key binding has); the ⇧ and ⌥ forms through the bindings.
        if case .send(let name) = CaptureKeys.action(command: true, shift: flags.contains(.shift), option: flags.contains(.option),
                                                     control: flags.contains(.control),
                                                     characters: event.charactersIgnoringModifiers, keyCode: event.keyCode) {
            text.doCommand(by: NSSelectorFromString(name))
        } else {
            text.keyDown(with: event)
        }
        return true
    }

    /// ⌘K is a second key for Search (Linear's command menu, DECISIONS
    /// 2026-12-14), in the main window only: no menu item can carry two
    /// shortcuts, so it is caught here, before the menus. The capture panel,
    /// Settings and the popovers' windows are left alone.
    static func commandKSearched(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags
        guard ListKeys.isSearchAlias(command: flags.contains(.command), shift: flags.contains(.shift),
                                     option: flags.contains(.option), control: flags.contains(.control),
                                     characters: event.charactersIgnoringModifiers, keyCode: event.keyCode),
              NSApp.keyWindow?.identifier?.rawValue.hasPrefix("main") == true,
              ListModel.main.menuState.searchEnabled
        else { return false }
        ListModel.main.beginSearch()
        return true
    }

    /// While a capture-panel pill's popover has the keys (its own window,
    /// so the panel's `performKeyEquivalent` never sees them), no Command
    /// chord may reach the hidden main window's menus: the panel's rule
    /// (`CaptureKeys.inPillPopover`) is carried out here instead.
    func pillPopoverTookChord(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags
        // Only the pill's own popover window: a child of the panel, never the
        // main window or Settings (a stray `pill` must not swallow ⌘Q there).
        guard capture.pill != nil, flags.contains(.command), let key = NSApp.keyWindow, !(key is CapturePanel),
              key.parent === capture.panel || key.className.contains("Popover"),
              key.identifier?.rawValue.hasPrefix("main") != true
        else { return false }
        let action = CaptureKeys.inPillPopover(CaptureKeys.action(
            command: true, shift: flags.contains(.shift), option: flags.contains(.option), control: flags.contains(.control),
            characters: event.charactersIgnoringModifiers, keyCode: event.keyCode))
        switch action {
        case .send(let selector): NSApp.sendAction(Selector(selector), to: nil, from: nil)
        case .paste: NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: nil)
        case .toField: (NSApp.keyWindow?.firstResponder as? NSTextView)?.interpretKeyEvents([event])
        default: break
        }
        return true
    }

    /// ⌃L is a second key for Edit Link… (Linear's add-link key; DECISIONS
    /// 2026-12-14), caught before the menus as ⌘K is. In the capture panel it
    /// opens the draft's link pill; in the main window the link popover of
    /// the open card (a ⌘N card's draft too) or the one selected row. In a
    /// text field it replaces Cocoa's "center the selection".
    func controlLEditsLink(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags
        guard ListKeys.isLinkAlias(command: flags.contains(.command), shift: flags.contains(.shift),
                                   option: flags.contains(.option), control: flags.contains(.control),
                                   characters: event.charactersIgnoringModifiers, keyCode: event.keyCode)
        else { return false }
        if NSApp.keyWindow is CapturePanel {
            capture.openPill(.link)
            return true
        }
        guard NSApp.keyWindow?.identifier?.rawValue.hasPrefix("main") == true, ListModel.main.menuState.linkEnabled
        else { return false }
        ListModel.main.openLinkPopover()
        return true
    }

    // Quitting with a title open keeps what was typed and drops a blank new task.
    func applicationWillTerminate(_ notification: Notification) {
        ListModel.main.closeEditor()
        #if DEBUG
        Drive.terminating()
        #endif
    }

    // Closing the window must not quit: the capture hotkey has to keep working.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

@main
struct DootApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = ListModel.main

    var body: some Scene {
        Window("Doot", id: "main") {
            MainView(model: model)
        }
        .defaultSize(width: 900, height: 600)
        .modelContainer(Store.container)
        .commands {
            TaskCommands(model: model)
            SettingsCommands()
        }
        Settings {
            SettingsView()
        }
        // Help > Keyboard Shortcuts (⌘/).
        Window("Keyboard Shortcuts", id: "shortcuts") {
            ShortcutsView()
        }
        .windowResizability(.contentSize)
        .defaultPosition(.center)
    }
}

/// `MenuState` (DootCore) is published by the window with `focusedSceneValue`
/// (RESEARCH Part 2, 7).
extension FocusedValues {
    @Entry var menuState: MenuState?
}

extension MenuState {
    /// SwiftUI rebuilds main-menu items only when a menu opens, so a shortcut
    /// pressed after the selection changed hit a stale, disabled item (seen
    /// with `make drive` on macOS 27). Rebuild them before every Command key
    /// press is matched against the menus.
    static func refreshMainMenu() {
        for item in NSApp.mainMenu?.items ?? [] {
            if let menu = item.submenu { menu.delegate?.menuNeedsUpdate?(menu) }
        }
    }
}

/// Every task command is a menu item (PLAN 8.6). Bare keys (Space, ⌫,
/// Return, J, K) are handled on the list and never appear here.
struct TaskCommands: Commands {
    let model: ListModel
    @FocusedValue(\.menuState) private var state
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        let state = state ?? MenuState()
        // A click on the due alert may have to bring the window back, and only
        // a SwiftUI scene can open it.
        let _ = DueAlerts.shared.openMainWindow = { openWindow(id: "main") }
        // Creates the View menu, with Hide Sidebar, instead of SwiftUI putting the toggle in Help.
        SidebarCommands()
        CommandGroup(replacing: .newItem) {
            Button("New Task") {
                // After ⌘W the app keeps running; bring the window back first.
                openWindow(id: "main")
                model.newTask()
            }
                .keyboardShortcut("n")
                .disabled(!state.newTaskEnabled)
            Divider()
            // Return opens a task; the list handles it, so no key equivalent here.
            Button("Open Task") { model.openTask() }
                .disabled(!state.openEnabled)
            Button("Close Task") { model.closeEditor() }
                .keyboardShortcut(.return)
                .disabled(!state.closeEnabled)
            // PLAN 8.6 and RESEARCH Part 2 put Open Link in File, after Close Task.
            Button("Open Link") { model.openLinks() }
                .keyboardShortcut("o")
                .disabled(!state.openLinkEnabled)
        }
        // Replaced so Edit has one "Delete" with ⌘⌫ (plain ⌫ reaches it from
        // the list through onDeleteCommand). Cut, Copy, Paste and Select All
        // go to the first responder as the standard items do.
        CommandGroup(replacing: .pasteboard) {
            Button("Cut") { send(#selector(NSText.cut(_:))) }.keyboardShortcut("x")
            // A text field with the keys copies its text; the list copies the
            // selected rows' titles, each with its link below (RESEARCH Part 2).
            Button("Copy") {
                if model.copyRowsHere { model.copyRows() } else { send(#selector(NSText.copy(_:))) }
            }
            .keyboardShortcut("c")
            Button("Copy Link") { model.copyLinks() }
                .keyboardShortcut("c", modifiers: [.command, .option])
                .disabled(!state.copyLinkEnabled)
            Button("Paste") { send(#selector(NSText.paste(_:))) }.keyboardShortcut("v")
            // Off while the date popover is open: ⌘⌫ there belongs to its
            // field (delete to the start of the line), not to the task.
            // Recover in Recently Deleted, as Finder's Put Back has ⌘⌫ in the Trash.
            Button(state.deleteTitle) { model.deleteOrRecover() }
                .keyboardShortcut(.delete)
                .disabled(!state.deleteEnabled)
            // Finder's keys for Delete Immediately and Empty Trash; both ask first.
            Button("Delete Immediately…") { model.confirmDeleteImmediately() }
                .keyboardShortcut(.delete, modifiers: [.command, .option])
                .disabled(!state.deleteImmediatelyEnabled)
            Button("Empty Recently Deleted…") {
                openWindow(id: "main")
                model.confirmEmpty()
            }
                .keyboardShortcut(.delete, modifiers: [.command, .shift])
                .disabled(!state.emptyEnabled)
            Button("Select All") { send(#selector(NSResponder.selectAll(_:))) }.keyboardShortcut("a")
            Divider()
            // Edit > Find > Search (RESEARCH Part 4): one global search.
            Menu("Find") {
                Button("Search") {
                    openWindow(id: "main")
                    model.beginSearch()
                }
                .keyboardShortcut("f")
                .disabled(!state.searchEnabled)
            }
        }
        // Window > Main Window (⌘0): brings the window back after ⌘W (PLAN 8.6).
        CommandGroup(before: .windowList) {
            Button("Main Window") {
                openWindow(id: "main")
                NSApp.activate()
            }
            .keyboardShortcut("0")
            Divider()
        }
        // Help: the shortcuts window, instead of a help book Doot does not have.
        CommandGroup(replacing: .help) {
            Button("Keyboard Shortcuts") { openWindow(id: "shortcuts") }
                .keyboardShortcut("/")
        }
        // The seven views in sidebar order (⌘1–⌘7), then next and previous (PLAN 8.6).
        CommandGroup(before: .sidebar) {
            ForEach(Array(ViewKind.allCases.enumerated()), id: \.element) { i, kind in
                Toggle(kind.title, isOn: Binding(get: { state.isChecked(kind) }, set: { _ in model.showFromMenu(kind) }))
                    .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")))
                    .disabled(!state.viewsEnabled)
            }
            Divider()
            Button("Next View") { model.showFromMenu(model.view.next(by: 1)) }
                .keyboardShortcut("}")
                .disabled(!state.viewsEnabled)
            Button("Previous View") { model.showFromMenu(model.view.next(by: -1)) }
                .keyboardShortcut("{")
                .disabled(!state.viewsEnabled)
            Divider()
        }
        CommandMenu("Task") {
            // Off while the date popover is open, so its field keeps its keys.
            let none = !state.taskItemsEnabled
            // The property standard's popover (S on the list), then the
            // statuses by position, as Linear's ⌥⌘1–⌥⌘3 (DECISIONS 2026-12-14).
            // In Progress and Done toggle back, as Space does.
            Button("Status…") { model.openStatusPopover() }
                .keyboardShortcut("s", modifiers: [.command, .shift])
                .disabled(none)
            Button("Mark as Todo") { model.setStatus(.todo) }
                .keyboardShortcut("1", modifiers: [.command, .option])
                .disabled(none)
            Button("Mark as In Progress") { model.toggleInProgress() }
                .keyboardShortcut("2", modifiers: [.command, .option])
                .disabled(none)
            Button("Mark as Done") { model.toggleDone() }
                .keyboardShortcut("3", modifiers: [.command, .option])
                .disabled(none)
            Divider()
            Button("Set Date…") { model.openDatePopover() }
                .keyboardShortcut("d")
                .disabled(none)
            // Things' ⌘T: plan for today, or take it off Today (DECISIONS
            // 2026-12-15). "Due today" is the date popover's Today preset.
            Button(state.planTitle) { model.togglePlanToday() }
                .keyboardShortcut("t")
                .disabled(!state.planEnabled)
            Button("Due Tomorrow") { model.dueTomorrow() }
                .keyboardShortcut("t", modifiers: [.command, .shift])
                .disabled(none)
            Button("Clear Date") { model.setDue(nil) }
                .keyboardShortcut("d", modifiers: [.command, .shift])
                .disabled(none)
            Divider()
            // The link's popover (the property standard): one saved task.
            Button("Edit Link…") { model.openLinkPopover() }
                .keyboardShortcut("l")
                .disabled(!state.linkEnabled)
            // Manual order (DECISIONS 2026-12-14): within the section, among
            // the tasks due the same day; the keyboard's drag.
            Button("Move Up") { model.shift(by: -1) }
                .keyboardShortcut(.upArrow, modifiers: [.command, .option])
                .disabled(!state.moveUpEnabled)
            Button("Move Down") { model.shift(by: 1) }
                .keyboardShortcut(.downArrow, modifiers: [.command, .option])
                .disabled(!state.moveDownEnabled)
            // One item that toggles: Inbox to Anytime and back (Things' ⇧⌘M).
            Button(state.moveTitle) { model.move() }
                .keyboardShortcut("m", modifiers: [.command, .shift])
                .disabled(!state.moveEnabled)
            Divider()
            Button("Reschedule Overdue") { model.rescheduleOverdue() }
                .keyboardShortcut("r", modifiers: [.command, .shift])
                .disabled(!state.rescheduleEnabled)
        }
    }

    private func send(_ action: Selector) {
        NSApp.sendAction(action, to: nil, from: nil)
    }
}
