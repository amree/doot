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
        // Pin the clock to the canvas's Thursday 10 December 2026 (it still
        // ticks, so creation order holds) and the calendar to Monday weeks,
        // so scripts do not depend on the day or the machine's settings.
        let start = Date()
        model.calendar = SampleData.calendar
        model.now = { SampleData.today.addingTimeInterval(Date().timeIntervalSince(start)) }
        model.dayChanged()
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
            guard let first = mainWindow() else {
                print("drive: no main window")
                exit(4)
            }
            NSApp.activate()
            first.makeKeyAndOrderFront(nil)
            try? await Task.sleep(for: .seconds(0.5))
            dump("0 start", first, model)
            var window = first
            for (n, step) in steps.enumerated() {
                await run(step, window, model)
                // Yield so each step is its own event, as a person's key presses are.
                try? await Task.sleep(for: .seconds(0.3))
                // ⌘W then ⌘N reopens the window as a new NSWindow.
                window = mainWindow() ?? window
                dump("\(n + 1) \(describe(step))", window, model)
            }
            print("drive: done")
            exit(0)
        }
    }

    private static func mainWindow() -> NSWindow? {
        NSApp.windows.first { $0.isVisible && $0.canBecomeMain }
    }

    /// Keys go where a person's would: the key window, which is the
    /// popover's own window while it is open.
    private static func target(_ window: NSWindow) -> NSWindow {
        NSApp.keyWindow ?? window
    }

    private static func popoverWindow() -> NSWindow? {
        NSApp.windows.first { $0.isVisible && String(describing: type(of: $0)).contains("Popover") }
    }

    private static func run(_ step: DriveStep, _ window: NSWindow, _ model: ListModel) async {
        switch step {
        case .seed(let count):
            SampleData.seed(model.context, now: model.now(), count: count)
        case .appearance(let name):
            NSApp.appearance = name == "light" ? NSAppearance(named: .aqua) : name == "dark" ? NSAppearance(named: .darkAqua) : nil
        case .expect(let expectation):
            if let failure = check(expectation, window, model) {
                print("  EXPECT FAILED: \(failure)")
                exit(1)
            }
            print("  ok")
        case .now(let y, let m, let d):
            let day = SampleData.calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 9))!
            let set = Date()
            model.now = { day.addingTimeInterval(Date().timeIntervalSince(set)) }
            // Only the notification tells the model; nothing else re-reads the clock.
            NotificationCenter.default.post(name: .NSCalendarDayChanged, object: nil)
        case .key(let press):
            send(press, to: target(window))
        case .type(let text):
            for c in text {
                let s = String(c)
                let upper = s != s.lowercased()
                send(.init(modifiers: upper ? [.shift] : [], key: s.lowercased()), to: target(window), characters: s)
                try? await Task.sleep(for: .seconds(0.02))
            }
        case .wait(let seconds):
            try? await Task.sleep(for: .seconds(seconds))
        case .shot(let path):
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            // A popover is a window of its own, so with one open take the
            // screen area of the main window instead (it must be in front).
            if let popover = popoverWindow() {
                let r = window.frame.union(popover.frame)
                let h = NSScreen.screens[0].frame.height
                p.arguments = ["-x", "-R", "\(Int(r.minX)),\(Int(h - r.maxY)),\(Int(r.width)),\(Int(r.height))", path]
            } else {
                p.arguments = ["-x", "-o", "-l", String(window.windowNumber), path]
            }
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
            // Command shortcuts with Shift or Option only match their menu
            // items when the characters come from the keyboard layout, as in
            // a real event: built from the key code through CGEvent (it is
            // only queued in this app, never posted to the system).
            if !flags.isDisjoint(with: [.shift, .option]), flags.contains(.command), code != 0 || press.key == "a",
               let cg = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: type == .keyDown) {
                var cgFlags: CGEventFlags = [.maskCommand]
                if flags.contains(.shift) { cgFlags.insert(.maskShift) }
                if flags.contains(.option) { cgFlags.insert(.maskAlternate) }
                if flags.contains(.control) { cgFlags.insert(.maskControl) }
                cg.flags = cgFlags
                if let event = NSEvent(cgEvent: cg), NSApp.keyWindow === window {
                    NSApp.postEvent(event, atStart: false)
                    continue
                }
            }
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
        let first = window.firstResponder
        var responder = first.map { String(describing: type(of: $0)) } ?? "none"
        if let field = (first as? NSTextView)?.delegate as? NSView {
            responder += " in \(field.window.map { String(describing: type(of: $0)) } ?? "no window")"
        }
        if let picker = (NSApp.keyWindow?.firstResponder ?? first) as? NSDatePicker { responder += " date=\(isoDay(picker.dateValue))" }
        let undo = window.undoManager.map { $0.canUndo ? "\"\($0.undoMenuItemTitle)\"" : "none" } ?? "no manager"
        let redo = window.undoManager.map { $0.canRedo ? "\"\($0.redoMenuItemTitle)\"" : "none" } ?? "no manager"
        print("[\(title)]")
        print("  active=\(NSApp.isActive) key=\(window.isKeyWindow) responder=\(responder) undo=\(undo) redo=\(redo)")
        let all = model.allItems()
        let counts = ViewKind.allCases.compactMap { model.count($0, from: all) }.map(String.init).joined(separator: " ")
        print("  view=\(model.view.title) counts=\(counts) popover=\(model.datePopoverID == nil ? "closed" : "open")")
        let sections = model.sections(from: all)
        if sections.isEmpty { print("  (empty)") }
        for (section, items) in sections {
            if section.kind != .plain { print("  -- \(header(section.kind, model))") }
            for item in items {
                let mark = model.selection.contains(item.id) ? ">" : " "
                let box = item.status == .done ? "[x]" : item.status == .inProgress ? "[~]" : "[ ]"
                let title = model.editingID == item.id ? "\(item.title.isEmpty ? "" : item.title) ✎ \"\(model.draft)\"" : item.title
                print("  \(mark) \(box) \(title)\(item.due.map { "  (due \($0))" } ?? "")")
            }
        }
    }

    /// A section header as the list draws it: "Overdue", "10 Today · Thursday".
    private static func header(_ kind: ListSection.Kind, _ model: ListModel) -> String {
        switch kind {
        case .plain: ""
        case .inProgress: "In progress"
        case .overdue: "Overdue"
        case .today: "Today"
        case .day(let d):
            { let h = DateRules.dayHeader(d, now: model.now(), calendar: model.calendar); return "\(h.number) \(h.weekday)" }()
        }
    }

    private static func isoDay(_ date: Date) -> String {
        let c = SampleData.calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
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

    /// nil when the expectation holds, else what was found.
    private static func check(_ e: DriveStep.Expectation, _ window: NSWindow, _ model: ListModel) -> String? {
        let rows = model.rows()
        let all = model.allItems()
        func found(_ value: Any?) -> String { "found \(value.map { "\"\($0)\"" } ?? "none")" }
        switch e {
        case .count(let n):
            return rows.count == n ? nil : "count \(n), found \(rows.count)"
        case .selected(let title):
            let selected = rows.filter { model.selection.contains($0.id) }.map(\.title)
            let ok = title.map { selected == [$0] } ?? selected.isEmpty
            return ok ? nil : "selected \(title ?? "none"), found \(selected)"
        case .status(let title, let status):
            let match = rows.first { $0.title == title }
            return match?.status == status ? nil : "\(status) \"\(title)\", " + found(match?.status)
        case .missing(let title):
            return rows.contains { $0.title == title } ? "missing \"\(title)\", but it is there" : nil
        case .editing(let draft):
            let open = model.editingID == nil ? nil : model.draft
            return open == draft ? nil : "editing \(draft ?? "none"), " + found(open)
        case .undo(let title):
            let undo = window.undoManager.flatMap { $0.canUndo ? $0.undoMenuItemTitle : nil }
            return undo == title ? nil : "undo \(title ?? "none"), " + found(undo)
        case .view(let title):
            return model.view.title == title ? nil : "view \(title), " + found(model.view.title)
        case .due(let title, let day):
            guard let match = all.first(where: { $0.title == title }) else { return "due \"\(title)\", no such task" }
            let actual = match.due?.description
            return actual == day ? nil : "due \"\(title)\" \(day ?? "none"), " + found(actual)
        case .sections(let text):
            let actual = model.sections(from: all).map { header($0.section.kind, model) }.joined(separator: " | ")
            return actual == text ? nil : "sections \"\(text)\", " + found(actual)
        case .counts(let n):
            let actual = ViewKind.allCases.compactMap { model.count($0, from: all) }
            return actual == n ? nil : "counts \(n), found \(actual)"
        case .popover(let open):
            return (model.datePopoverID != nil) == open && (popoverWindow() != nil) == open
                ? nil : "popover \(open ? "open" : "closed"), model \(model.datePopoverID != nil), window \(popoverWindow() != nil)"
        case .focus(let what):
            let key = target(window)
            let responder = key.isVisible ? key.firstResponder : nil
            let name = responder.map { String(describing: type(of: $0)) } ?? "nothing (no window)"
            // The popover's field may use the main window's field editor; its
            // delegate is the field, which knows its window.
            let fieldWindow = ((responder as? NSTextView)?.delegate as? NSView)?.window
            let inPopover = key !== window || (fieldWindow != nil && fieldWindow === popoverWindow())
            // Two lists: the sidebar is the one at the window's left edge.
            let inSidebar = (responder as? NSView).map { $0.convert($0.bounds, to: nil).minX < 40 && $0.bounds.width < 400 } ?? false
            let actual = responder is NSText ? (inPopover ? "popover" : "text")
                : name.contains("List") ? (inSidebar ? "sidebar" : "list") : name
            return actual == what ? nil : "focus \(what), found \(actual)"
        }
    }

    private static func describe(_ step: DriveStep) -> String {
        switch step {
        case .seed(let n): n.map { "seed \($0)" } ?? "seed"
        case .appearance(let a): "appearance \(a)"
        case .now(let y, let m, let d): "now \(y)-\(m)-\(d)"
        case .expect(let e): "expect \(e)"
        case .key(let p): "key " + (p.modifiers.map(\.rawValue).sorted() + [p.key]).joined(separator: "+")
        case .type(let t): "type \"\(t)\""
        case .wait(let s): "wait \(s)"
        case .shot(let p): "shot \(p)"
        case .menu: "menu"
        }
    }
}
#endif
