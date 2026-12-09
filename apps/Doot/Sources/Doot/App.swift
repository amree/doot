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
        // No "New Tab" items, so ⌘T stays free for Due Today (M2).
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // The unbundled `make run` binary starts as a background process with
        // no Dock icon or menu bar. A no-op inside the real .app.
        NSApp.setActivationPolicy(.regular)
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.modifierFlags.contains(.command) { MenuState.refreshMainMenu() }
            return event
        }
        capture = CaptureController(model: .main)
        KeyboardShortcuts.onKeyDown(for: .capture) { [capture] in capture?.toggle() }
        #if DEBUG
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--snapshots"), i + 1 < args.count {
            Snapshots.run(to: URL(fileURLWithPath: args[i + 1]))
            exit(0)
        }
        if let i = args.firstIndex(of: "--drive"), i + 1 < args.count {
            Drive.start(script: args[i + 1], model: .main, capture: capture)
        }
        #endif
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
    }
}

/// What the menus need to know to enable their items. Published by the
/// window with `focusedSceneValue` (RESEARCH Part 2, 7).
struct MenuState: Equatable {
    var selected = 0
    var editing = false
    var hasOverdue = false
    var view: ViewKind = .today
    var popover = false
}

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
        // Creates the View menu, with Hide Sidebar, instead of SwiftUI putting the toggle in Help.
        SidebarCommands()
        CommandGroup(replacing: .newItem) {
            Button("New Task") {
                // After ⌘W the app keeps running; bring the window back first.
                openWindow(id: "main")
                model.newTask()
            }
                .keyboardShortcut("n")
            Divider()
            // Return opens a task; the list handles it, so no key equivalent here.
            Button("Open Task") { model.openTask() }
                .disabled(state.selected != 1 || state.editing)
            Button("Close Task") { model.closeEditor() }
                .keyboardShortcut(.return)
                .disabled(!state.editing)
        }
        // Replaced so Edit has one "Delete" with ⌘⌫ (plain ⌫ reaches it from
        // the list through onDeleteCommand). Cut, Copy, Paste and Select All
        // go to the first responder as the standard items do.
        CommandGroup(replacing: .pasteboard) {
            Button("Cut") { send(#selector(NSText.cut(_:))) }.keyboardShortcut("x")
            Button("Copy") { send(#selector(NSText.copy(_:))) }.keyboardShortcut("c")
            Button("Paste") { send(#selector(NSText.paste(_:))) }.keyboardShortcut("v")
            // Off while the date popover is open: ⌘⌫ there belongs to its
            // field (delete to the start of the line), not to the task.
            Button("Delete") { model.deleteSelection() }
                .keyboardShortcut(.delete)
                .disabled(state.selected == 0 || state.popover)
            Button("Select All") { send(#selector(NSResponder.selectAll(_:))) }.keyboardShortcut("a")
        }
        // The seven views in sidebar order, then next and previous (PLAN 8.6).
        CommandGroup(before: .sidebar) {
            ForEach(Array(ViewKind.allCases.enumerated()), id: \.element) { i, kind in
                Toggle(kind.title, isOn: Binding(get: { state.view == kind }, set: { _ in model.showFromMenu(kind) }))
                    .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")))
            }
            Divider()
            Button("Next View") { model.showFromMenu(model.view.next(by: 1)) }
                .keyboardShortcut("}")
            Button("Previous View") { model.showFromMenu(model.view.next(by: -1)) }
                .keyboardShortcut("{")
            Divider()
        }
        CommandMenu("Task") {
            // Off while the date popover is open, so its field keeps its keys.
            let none = (state.selected == 0 && !state.editing) || state.popover
            // ⌘K toggles Done ↔ Todo, like Space; ⌥⌘K is the plain Mark as Todo.
            Button("Mark as Done") { model.toggleDone() }
                .keyboardShortcut("k")
                .disabled(none)
            Button("Mark as In Progress") { model.toggleInProgress() }
                .keyboardShortcut("k", modifiers: [.command, .shift])
                .disabled(none)
            Button("Mark as Todo") { model.setStatus(.todo) }
                .keyboardShortcut("k", modifiers: [.command, .option])
                .disabled(none)
            Divider()
            Button("Set Date…") { model.openDatePopover() }
                .keyboardShortcut("d", modifiers: [.command, .shift])
                .disabled(none)
            Button("Due Today") { model.dueToday() }
                .keyboardShortcut("t")
                .disabled(none)
            Button("Due Tomorrow") { model.dueTomorrow() }
                .keyboardShortcut("t", modifiers: [.command, .shift])
                .disabled(none)
            Button("Clear Date") { model.setDue(nil) }
                .keyboardShortcut("i", modifiers: [.command, .shift])
                .disabled(none)
            Divider()
            Button("Reschedule Overdue") { model.rescheduleOverdue() }
                .keyboardShortcut("r", modifiers: [.command, .shift])
                .disabled(!state.hasOverdue || state.popover)
        }
    }

    private func send(_ action: Selector) {
        NSApp.sendAction(action, to: nil, from: nil)
    }
}
