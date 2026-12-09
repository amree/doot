#if DEBUG
import AppKit
import DootCore

/// `make drive`: runs a script of key presses inside the app and prints the
/// state after each step. Debug builds only. The keys are NSEvents sent to
/// the app's own window, so they take the real routes: menu key equivalents,
/// the list's key handlers, the text field. No Accessibility permission is
/// involved, because nothing leaves the process. Script format: `DriveStep`.
enum Drive {
    static func start(script path: String, model: ListModel) {
        setvbuf(stdout, nil, _IOLBF, 0)
        let steps: [DriveStep]
        do {
            steps = try DriveStep.parse(String(contentsOfFile: path, encoding: .utf8))
        } catch {
            print("drive: \(error)")
            exit(2)
        }
        // A hung step must never leave Doot running.
        let budget = 20 + steps.reduce(0.0) { if case .wait(let s) = $1 { $0 + s } else { $0 + 1 } }
        Thread.detachNewThread {
            Thread.sleep(forTimeInterval: budget)
            print("drive: watchdog fired after \(Int(budget)) s")
            exit(3)
        }
        Task {
            try? await Task.sleep(for: .seconds(1))
            guard let window = NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }) else {
                print("drive: no main window")
                exit(4)
            }
            NSApp.activate()
            window.makeKeyAndOrderFront(nil)
            try? await Task.sleep(for: .seconds(0.5))
            dump("0 start", window, model)
            for (n, step) in steps.enumerated() {
                await run(step, window, model)
                // Yield so each step is its own event, as a person's key presses are.
                try? await Task.sleep(for: .seconds(0.3))
                dump("\(n + 1) \(describe(step))", window, model)
            }
            print("drive: done")
            exit(0)
        }
    }

    private static func run(_ step: DriveStep, _ window: NSWindow, _ model: ListModel) async {
        switch step {
        case .seed:
            SampleData.seed(model.context, now: model.now())
        case .key(let press):
            send(press, to: window)
        case .type(let text):
            for c in text {
                let s = String(c)
                let upper = s != s.lowercased()
                send(.init(modifiers: upper ? [.shift] : [], key: s.lowercased()), to: window, characters: s)
                try? await Task.sleep(for: .seconds(0.02))
            }
        case .wait(let seconds):
            try? await Task.sleep(for: .seconds(seconds))
        case .shot(let path):
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            p.arguments = ["-x", "-o", "-l", String(window.windowNumber), path]
            try? p.run()
            p.waitUntilExit()
            print("  screenshot: \(path) (exit \(p.terminationStatus))")
        case .menu:
            // What a person sees on opening each menu.
            MenuState.refreshMainMenu()
            NSApp.mainMenu?.update()
            for item in NSApp.mainMenu?.items ?? [] { printMenu(item.submenu, path: item.title) }
        }
    }

    // MARK: Keys

    private static let named: [String: (String, UInt16)] = [
        "return": ("\r", 36), "esc": ("\u{1b}", 53), "space": (" ", 49), "delete": ("\u{8}", 51) /* U+0008: what menu ⌘⌫ items match */, "tab": ("\t", 48),
        "left": (String(UnicodeScalar(0xF702)!), 123), "right": (String(UnicodeScalar(0xF703)!), 124),
        "down": (String(UnicodeScalar(0xF701)!), 125), "up": (String(UnicodeScalar(0xF700)!), 126),
    ]
    /// ANSI key codes; unlisted characters send 0, which only text input sees.
    private static let codes: [Character: UInt16] = Dictionary(uniqueKeysWithValues: zip(
        "asdfhgzxcv\u{0}bqweryt123465=97-80]ou[ip\u{0}lj'k;\\,/nm.", (0...47).map(UInt16.init)
    ).filter { $0.0 != "\u{0}" })

    private static func send(_ press: DriveStep.KeyPress, to window: NSWindow, characters: String? = nil) {
        // Shift is part of charactersIgnoringModifiers ("Z" for ⇧⌘Z), as in a real event.
        let shifted = press.modifiers.contains(.shift) && press.key.count == 1
        let (plain, code) = named[press.key] ?? (shifted ? press.key.uppercased() : press.key, codes[Character(press.key)] ?? 0)
        var flags: NSEvent.ModifierFlags = []
        if press.modifiers.contains(.cmd) { flags.insert(.command) }
        if press.modifiers.contains(.shift) { flags.insert(.shift) }
        if press.modifiers.contains(.opt) { flags.insert(.option) }
        if press.modifiers.contains(.ctrl) { flags.insert(.control) }
        if ["up", "down", "left", "right"].contains(press.key) { flags.formUnion([.function, .numericPad]) }
        let chars = characters ?? plain
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let event = NSEvent.keyEvent(
                with: type, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, characters: chars,
                charactersIgnoringModifiers: plain, isARepeat: false, keyCode: code)
            else { continue }
            // The normal route: queued like a real key press, so NSApplication's
            // event loop dispatches it (menu key equivalents, then the first
            // responder) and closes the undo group after it, as for a person.
            // Without key status, route it by hand.
            if NSApp.keyWindow === window {
                NSApp.postEvent(event, atStart: false)
            } else if type == .keyDown, !flags.isDisjoint(with: [.command, .control]),
                      window.performKeyEquivalent(with: event) || NSApp.mainMenu?.performKeyEquivalent(with: event) == true {
                continue
            } else {
                window.sendEvent(event)
            }
        }
    }

    // MARK: Output

    private static func dump(_ title: String, _ window: NSWindow, _ model: ListModel) {
        let responder = window.firstResponder.map { String(describing: type(of: $0)) } ?? "none"
        let undo = window.undoManager.map { $0.canUndo ? "\"\($0.undoMenuItemTitle)\"" : "none" } ?? "no manager"
        let redo = window.undoManager.map { $0.canRedo ? "\"\($0.redoMenuItemTitle)\"" : "none" } ?? "no manager"
        print("[\(title)]")
        print("  active=\(NSApp.isActive) key=\(window.isKeyWindow) responder=\(responder) undo=\(undo) redo=\(redo)")
        let rows = model.rows()
        if rows.isEmpty { print("  (empty)") }
        for item in rows {
            let mark = model.selection.contains(item.id) ? ">" : " "
            let box = item.status == .done ? "[x]" : item.status == .inProgress ? "[~]" : "[ ]"
            let title = model.editingID == item.id ? "\(item.title.isEmpty ? "" : item.title) ✎ \"\(model.draft)\"" : item.title
            print("  \(mark) \(box) \(title)")
        }
    }

    private static func printMenu(_ menu: NSMenu?, path: String) {
        for item in menu?.items ?? [] where !item.isSeparatorItem {
            if item.hasSubmenu { printMenu(item.submenu, path: "\(path) > \(item.title)"); continue }
            var key = item.keyEquivalent
            if key == "\r" { key = "↩" } else if key == "\u{8}" || key == "\u{7f}" { key = "⌫" }
            let mods = item.keyEquivalentModifierMask
            let shortcut = key.isEmpty ? "" : (mods.contains(.control) ? "⌃" : "") + (mods.contains(.option) ? "⌥" : "")
                + (mods.contains(.shift) ? "⇧" : "") + (mods.contains(.command) ? "⌘" : "") + key.uppercased()
            print("  menu: \(path) > \(item.title) \(shortcut)\(item.isEnabled ? "" : " (disabled)")")
        }
    }

    private static func describe(_ step: DriveStep) -> String {
        switch step {
        case .seed: "seed"
        case .key(let p): "key " + (p.modifiers.map(\.rawValue).sorted() + [p.key]).joined(separator: "+")
        case .type(let t): "type \"\(t)\""
        case .wait(let s): "wait \(s)"
        case .shot(let p): "shot \(p)"
        case .menu: "menu"
        }
    }
}
#endif
