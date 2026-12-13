#if DEBUG
import AppKit
import Carbon.HIToolbox
import DootCore
import KeyboardShortcuts

/// `make drive`: runs a script of key presses inside the app and prints the
/// state after each step. Debug builds only. The keys are NSEvents sent to
/// the app's own window, so they take the real routes: menu key equivalents,
/// the list's key handlers, the text field. No Accessibility permission is
/// involved, because nothing leaves the process. Script format: `DriveStep`.
enum Drive {
    private static var capture: CaptureController!
    private static var frontmostAtStart: URL?
    /// Steps left to run. Quitting with any left is a failure: before this,
    /// a ⌘Q that got through ended the run with exit 0 and the rest unchecked.
    private static var remaining: Int?

    /// From `applicationWillTerminate`. The relaunch scripts end on ⌘Q.
    static func terminating() {
        guard let remaining, remaining > 0 else { return }
        print("  EXPECT FAILED: Doot quit with \(remaining) steps left")
        exit(1)
    }
    private static var broughtOtherAppForward = false

    private static func finish(_ code: Int32) -> Never {
        if broughtOtherAppForward, let url = frontmostAtStart { open([url.path]) }
        exit(code)
    }

    /// `open`: LaunchServices activates an app even when Doot is in the
    /// background, where NSRunningApplication.activate() is refused.
    private static func open(_ arguments: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = arguments
        try? p.run()
        p.waitUntilExit()
    }

    static func start(script path: String, model: ListModel, capture: CaptureController) {
        self.capture = capture
        self.model = model
        // Never the network, never the pasteboard, never a browser: link
        // fetches go through the real URLSession code to a stub that serves
        // fixtures and counts requests; `paste` supplies the clipboard title;
        // Open Link records the URL instead of opening it.
        Links.fetcher = SessionLinkFetcher(configuration: LinkFetch.configuration(protocolClasses: [DriveStub.self]),
                                           resolve: { _ in [] })
        Links.simulateOpen = true
        DraftField.clipboardTitle = { pasteTitle }
        CaptureController.fakeClipboardLink = false
        // Scripts that bring another app forward put this one back at the end,
        // so the next script starts the same way (Doot activates at launch
        // only when the app that launched it is frontmost).
        frontmostAtStart = NSWorkspace.shared.frontmostApplication?.bundleURL
        setvbuf(stdout, nil, _IOLBF, 0)
        // Pin the clock to the canvas's Thursday 10 December 2026 (it still
        // ticks, so creation order holds) and the calendar to Monday weeks,
        // so scripts do not depend on the day or the machine's settings.
        let start = Date()
        model.calendar = SampleData.calendar
        model.now = { SampleData.today.addingTimeInterval(Date().timeIntervalSince(start)) }
        model.dayChanged()
        // The last purge's day in memory: a pinned clock never leaves one in the defaults.
        model.purgeDayDefaults = nil
        model.purgeIfNewDay()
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
            // The window's saved frame (a `size` step, a person's resize)
            // must not change what a script sees: start at the default size.
            let top = first.frame.maxY
            first.setContentSize(NSSize(width: 900, height: 600))
            first.setFrameTopLeftPoint(NSPoint(x: first.frame.minX, y: top))
            NSApp.activate()
            first.makeKeyAndOrderFront(nil)
            try? await Task.sleep(for: .seconds(0.5))
            // M3: which candidate hotkeys the system already uses (symbolic hotkeys).
            let taken = { (s: KeyboardShortcuts.Shortcut) in "\(s) taken by system: \(s.isTakenBySystem)" }
            print("drive: \(taken(.init(.space, modifiers: [.control, .option]))); \(taken(.init(.space, modifiers: [.option])))")
            dump("0 start", first, model)
            var window = first
            for (n, step) in steps.enumerated() {
                remaining = steps.count - n - 1
                await run(step, window, model)
                // Yield so each step is its own event, as a person's key presses are.
                try? await Task.sleep(for: .seconds(0.3))
                // ⌘W then ⌘N reopens the window as a new NSWindow.
                window = mainWindow() ?? window
                dump("\(n + 1) \(describe(step))", window, model)
            }
            print("drive: done")
            finish(0)
        }
    }

    /// The main window, not Settings (which can become main too).
    private static func mainWindow() -> NSWindow? {
        NSApp.windows.first { $0.isVisible && $0.canBecomeMain && $0.identifier?.rawValue.hasPrefix("main") == true }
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
        case .seedDemo:
            SampleData.seedDemo(model.context, now: model.now())
        case .appearance(let name):
            NSApp.appearance = name == "light" ? NSAppearance(named: .aqua) : name == "dark" ? NSAppearance(named: .darkAqua) : nil
        case .expect(let expectation):
            if let failure = check(expectation, window, model) {
                print("  EXPECT FAILED: \(failure)")
                finish(1)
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
            // A popover or the capture panel is a window of its own, so with
            // one open take the screen area of the main window instead (it
            // must be in front), over a plain backdrop in the store pages'
            // colour: the corners and edges show that, never the desktop.
            let panelOpen = capture.panel.isVisible
            if let popover = popoverWindow() ?? (panelOpen ? capture.panel : nil) {
                // Top left, away from the top-right corner, where notification
                // banners sit above any window (one got into a store shot).
                if !panelOpen, let v = (window.screen ?? NSScreen.screens[0]).visibleFrame as NSRect? {
                    window.setFrameTopLeftPoint(NSPoint(x: v.minX + 70, y: v.maxY - 70))
                }
                if panelOpen {
                    // The panel over the middle of the window's upper part.
                    let f = capture.panel.frame
                    window.setFrameOrigin(NSPoint(x: f.midX - window.frame.width / 2, y: f.maxY + 70 - window.frame.height))
                }
                let backdrop = Self.backdrop(below: window)
                try? await Task.sleep(for: .seconds(0.4))
                // With the popover, a margin keeps the window's own shadow whole.
                let r = panelOpen ? window.frame : window.frame.union(popover.frame).insetBy(dx: -60, dy: -60)
                let h = NSScreen.screens[0].frame.height
                screencapture(["-x", "-R", "\(Int(r.minX)),\(Int(h - r.maxY)),\(Int(r.width)),\(Int(r.height))", path])
                backdrop.orderOut(nil)
            } else {
                screencapture(["-x", "-o", "-l", String(window.windowNumber), path])
            }
        case .shotPanel(let path):
            // The screen around the panel, so whatever is behind it shows.
            let r = capture.panel.frame.insetBy(dx: -120, dy: -90)
            let h = NSScreen.screens[0].frame.height
            screencapture(["-x", "-R", "\(Int(r.minX)),\(Int(h - r.maxY)),\(Int(r.width)),\(Int(r.height))", path])
        case .shotWindow(let path):
            screencapture(["-x", "-o", "-l", String((NSApp.keyWindow ?? window).windowNumber), path])
        case .hotkey:
            // The same call the KeyboardShortcuts handler makes. A real press
            // cannot be simulated: CGEvent.postToPid to Doot's own pid was
            // never delivered without Accessibility (DECISIONS, M3).
            guard let action = CaptureController.hotkeyAction else {
                print("  EXPECT FAILED: the capture hotkey was never registered")
                finish(1)
            }
            action()
        case .activate(let bundleID):
            broughtOtherAppForward = true
            open(["-b", bundleID])
            try? await Task.sleep(for: .seconds(0.7))
        case .menuItem(let title):
            MenuState.refreshMainMenu()
            NSApp.mainMenu?.update()
            guard let (menu, index) = findMenuItem(title, in: NSApp.mainMenu) else {
                print("  EXPECT FAILED: no menu item \"\(title)\"")
                finish(1)
            }
            menu.performActionForItem(at: index)
        case .unhide:
            NSApp.unhide(nil)
            try? await Task.sleep(for: .seconds(0.3))
        case .settingsReset:
            KeyboardShortcuts.reset(.capture)
            UserDefaults.standard.removeObject(forKey: Prefs.fetchLinkTitles)
            UserDefaults.standard.removeObject(forKey: Prefs.appearance)
            NSApp.appearance = nil
            LoginItem.shared.set(false)
        case .paste(let text, let title):
            // As ⌘V would: the text goes into the focused field in one
            // insertion, which the field reads as a paste.
            guard let editor = NSApp.keyWindow?.firstResponder as? NSTextView else {
                print("  EXPECT FAILED: paste with no text field focused")
                finish(1)
            }
            pasteTitle = title
            if let draftEditor = editor as? DraftFieldEditor { draftEditor.insertAsPaste(text) }
            else { editor.insertText(text, replacementRange: editor.selectedRange()) }
            pasteTitle = nil
        case .clipboard(let link):
            CaptureController.fakeClipboardLink = link
        case .size(let w, let h):
            // Top left kept, as a drag of the bottom-right corner does.
            let top = window.frame.maxY
            window.setContentSize(NSSize(width: w, height: h))
            window.setFrameTopLeftPoint(NSPoint(x: window.frame.minX, y: top))
            try? await Task.sleep(for: .seconds(0.4))
        case .alert(let confirm):
            // A click on the button, as a person would; `key return` and
            // `key esc` reach the sheet as keys (it is the key window).
            guard let alert = Confirm.current else {
                print("  EXPECT FAILED: alert \(confirm ? "confirm" : "cancel") with no alert on screen")
                finish(1)
            }
            alert.buttons[confirm ? 0 : 1].performClick(nil)
            try? await Task.sleep(for: .seconds(0.4))
        case .menu:
            // What a person sees on opening each menu.
            MenuState.refreshMainMenu()
            NSApp.mainMenu?.update()
            for item in NSApp.mainMenu?.items ?? [] { printMenu(item.submenu, path: item.title) }
        }
    }

    /// The panel's hints, else the ⌘N card's.
    private static var hintsText: String {
        let hints = capture.isOpen ? capture.hints : model?.state.editor?.draft?.hints ?? []
        return hints.map { ($0.keys + [$0.label]).joined(separator: " ") }.joined(separator: " | ")
    }
    private static weak var model: ListModel?
    /// The clipboard title the `paste` step pretends the pasteboard carried.
    private static var pasteTitle: String?
    /// The panel's draft, else the ⌘N card's (one implementation, two places).
    private static var draft: CaptureDraft? { capture.isOpen ? capture.draft : model?.state.editor?.draft }

    /// A screen-sized window just below `window`, in shots.html's page colour.
    private static func backdrop(below window: NSWindow) -> NSWindow {
        let screen = window.screen ?? NSScreen.screens[0]
        let w = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false
        let dark = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        w.backgroundColor = dark ? NSColor(srgbRed: 0x15 / 255, green: 0x15 / 255, blue: 0x1C / 255, alpha: 1)
                                 : NSColor(srgbRed: 0xFB / 255, green: 0xFB / 255, blue: 1, alpha: 1)
        w.order(.below, relativeTo: window.windowNumber)
        return w
    }

    private static func screencapture(_ arguments: [String]) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        p.arguments = arguments
        try? p.run()
        p.waitUntilExit()
        print("  screenshot: \(arguments.last!) (exit \(p.terminationStatus))")
    }

    private static func findMenuItem(_ title: String, in menu: NSMenu?) -> (NSMenu, Int)? {
        for (i, item) in (menu?.items ?? []).enumerated() {
            if item.title == title, !item.hasSubmenu { return (menu!, i) }
            if let found = findMenuItem(title, in: item.submenu) { return found }
        }
        return nil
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

    /// Whether a visible `NSSearchField` is under `view` (the toolbar's).
    private static func searchFieldShown(in view: NSView?) -> Bool {
        guard let view, !view.isHiddenOrHasHiddenAncestor else { return false }
        if view is NSSearchField, view.bounds.width > 0 { return true }
        return view.subviews.contains { searchFieldShown(in: $0) }
    }

    private static func dump(_ title: String, _ window: NSWindow, _ model: ListModel) {
        let first = (NSApp.keyWindow ?? window).firstResponder
        var responder = first.map { String(describing: type(of: $0)) } ?? "none"
        if let field = (first as? NSTextView)?.delegate as? NSView {
            responder += " in \(field.window.map { String(describing: type(of: $0)) } ?? "no window")"
        }
        if let picker = (NSApp.keyWindow?.firstResponder ?? first) as? NSDatePicker { responder += " date=\(isoDay(picker.dateValue))" }
        let undo = window.undoManager.map { $0.canUndo ? "\"\($0.undoMenuItemTitle)\"" : "none" } ?? "no manager"
        let redo = window.undoManager.map { $0.canRedo ? "\"\($0.redoMenuItemTitle)\"" : "none" } ?? "no manager"
        print("[\(title)]")
        // A crash dialog from an earlier run takes the keys (review M6 nit).
        if NSWorkspace.shared.frontmostApplication?.localizedName == "UserNotificationCenter" {
            print("  drive: a system dialog is frontmost (a crash report?): dismiss it with `killall UserNotificationCenter`")
        }
        print("  active=\(NSApp.isActive) frontmost=\(frontmostIsDoot ? "Doot" : NSWorkspace.shared.frontmostApplication?.localizedName ?? "none") key=\(window.isKeyWindow) responder=\(responder) undo=\(undo) redo=\(redo)")
        let all = model.allItems()
        let counts = ViewKind.allCases.compactMap { model.count($0, from: all) }.map(String.init).joined(separator: " ")
        let shortcut = KeyboardShortcuts.getShortcut(for: .capture).map { "\($0)" } ?? "none"
        let chip = capture.match.map { " chip=\(DateParser.chipText($0.day, now: model.today, calendar: model.calendar)) phrase=\"\($0.phrase)\"" } ?? ""
        if let d = draft {
            let link = d.link.map { " link=\($0.label)\(d.linkStatus.map { " (\($0))" } ?? "")" } ?? ""
            print("  hints=\(hintsText)\(chip)\(link)\(d.added.map { " added=\"\($0)\"" } ?? "") fetches=\(Links.fetches) requests=\(DriveStub.count)")
        }
        print("  panel=\(capture.isOpen ? "open \"\(capture.text)\"" : "closed") keyWindow=\(NSApp.keyWindow.map { "\"\($0.title)\" \(type(of: $0))" } ?? "none") shortcut=\(shortcut) fetch=\(fetchLinkTitles) login=\(LoginItem.shared.isOn)")
        if let alert = Confirm.current { print("  alert=\"\(alert.messageText)\" buttons=\(alert.buttons.map(\.title).joined(separator: " | "))") }
        print("  view=\(model.isSearching ? "Search \"\(model.query)\"" : model.view.title) counts=\(counts) popover=\(model.datePopoverID == nil ? "closed" : "open")")
        let sections = model.sections(from: all)
        if sections.isEmpty { print("  (empty)") }
        for (section, items) in sections {
            if section.kind != .plain { print("  -- \(header(section.kind, model))") }
            for item in items {
                let mark = model.selection.contains(item.id) ? ">" : " "
                let box = item.status == .done ? "[x]" : item.status == .inProgress ? "[~]" : "[ ]"
                let title = model.editingID == item.id ? "\(item.title.isEmpty ? "" : item.title) ✎ \"\(model.draft)\"" : item.title
                let left = item.deletedAt.map { "  (\(RecentlyDeleted.daysLeftText(RecentlyDeleted.daysLeft(deletedAt: $0, now: model.today, calendar: model.calendar))) left)" } ?? ""
                print("  \(mark) \(box) \(title)\(item.due.map { "  (due \($0))" } ?? "")\(left)")
            }
        }
    }

    /// A section header as the list draws it: "Overdue", "Next Week 14 – 20 Dec",
    /// "Later", "10 Today · Thursday".
    private static func header(_ kind: ListSection.Kind, _ model: ListModel) -> String {
        switch kind {
        case .plain: ""
        case .inProgress: "In progress"
        case .overdue: "Overdue"
        case .today: "Today"
        case .done: "Done"
        case .view(let v): v.title
        case .upcoming(let r):
            ([r.title] + [ViewRules.rangeLabel(r, now: model.today, calendar: model.calendar)].compactMap { $0 }).joined(separator: " ")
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

    private static var frontmostIsDoot: Bool {
        NSWorkspace.shared.frontmostApplication?.processIdentifier == ProcessInfo.processInfo.processIdentifier
    }

    private static var fetchLinkTitles: Bool {
        UserDefaults.standard.object(forKey: Prefs.fetchLinkTitles) as? Bool ?? true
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
            let shown = model.isSearching ? "Search" : model.view.title
            return shown == title ? nil : "view \(title), " + found(shown)
        case .due(let title, let day):
            guard let match = all.first(where: { $0.title == title }) else { return "due \"\(title)\", no such task" }
            let actual = match.due?.description
            return actual == day ? nil : "due \"\(title)\" \(day ?? "none"), " + found(actual)
        case .sections(let text):
            let actual = model.sections(from: all).map { header($0.section.kind, model) }.joined(separator: " | ")
            return actual == text ? nil : "sections \"\(text)\", " + found(actual)
        case .counts(let n):
            let actual = [ViewKind.inbox, .today, .upcoming].compactMap { model.count($0, from: all) }
            return actual == n ? nil : "counts \(n), found \(actual)"
        case .popover(let open):
            return (model.datePopoverID != nil) == open && (popoverWindow() != nil) == open
                ? nil : "popover \(open ? "open" : "closed"), model \(model.datePopoverID != nil), window \(popoverWindow() != nil)"
        case .panel(let open):
            return capture.isOpen == open ? nil : "panel \(open ? "open" : "closed"), found \(capture.isOpen ? "open" : "closed")"
        case .capture(let text):
            let actual = capture.isOpen ? capture.text : nil
            return actual == text ? nil : "capture \(text ?? "none"), " + found(actual)
        case .chip(let text):
            // The panel's draft, else the ⌘N card's (one implementation, two places).
            let actual = capture.isOpen ? capture.draft.chipText : model.state.editor?.draft?.chipText
            return actual == text ? nil : "chip \(text ?? "none"), " + found(actual)
        case .hints(let text):
            let actual = hintsText
            return actual == text ? nil : "hints \"\(text)\", " + found(actual)
        case .active(let active):
            // The frontmost app as the system sees it (it owns the menu bar).
            // NSApp.isActive turns true whenever a Doot window is key, the
            // non-activating panel included, so it cannot tell.
            return frontmostIsDoot == active ? nil : "active \(active), frontmost is \(NSWorkspace.shared.frontmostApplication?.localizedName ?? "none")"
        case .shortcut(let text):
            let actual = KeyboardShortcuts.getShortcut(for: .capture).map { "\($0)" }
            return actual == text ? nil : "shortcut \(text ?? "none"), " + found(actual)
        case .setting(let name, let on):
            let actual = name == "fetch" ? fetchLinkTitles : LoginItem.shared.isOn
            return actual == on ? nil : "setting \(name) \(on ? "on" : "off"), found \(actual ? "on" : "off")"
        case .appearance(let name):
            let stored = Appearance.stored.rawValue
            let app = NSApp.appearance.map { $0.name == .darkAqua ? "dark" : "light" } ?? "system"
            return stored == name && app == name ? nil : "appearance \(name), stored \(stored), app \(app)"
        case .note(let text):
            let actual = capture.isOpen ? capture.draft.note : model.editingID == nil ? nil : model.note
            return actual == text ? nil : "note \(text ?? "none"), " + found(actual)
        case .window(let title):
            return NSApp.keyWindow?.title == title ? nil : "window \(title), " + found(NSApp.keyWindow?.title)
        case .mainWindow(let shown):
            let actual = !NSApp.isHidden && NSApp.windows.contains { $0.isVisible && $0.identifier?.rawValue.hasPrefix("main") == true }
            return actual == shown ? nil : "mainwindow \(shown ? "shown" : "hidden"), found \(actual ? "shown" : "hidden")"
        case .hotkeyRegistered:
            guard CaptureController.hotkeyAction != nil else { return "hotkey registered, but registerHotkey() was never called" }
            guard let shortcut = KeyboardShortcuts.getShortcut(for: .capture) else { return "hotkey registered, but no shortcut is set" }
            // Carbon refuses a second registration of a key combination this
            // process already holds: if ours succeeds, KeyboardShortcuts did not
            // register it (or another app holds it and it failed for us too).
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(UInt32(shortcut.carbonKeyCode), UInt32(shortcut.carbonModifiers),
                                             EventHotKeyID(signature: 0x44525654, id: 1), GetEventDispatcherTarget(), 0, &ref)
            if let ref { UnregisterEventHotKey(ref) }
            return status == eventHotKeyExistsErr ? nil : "hotkey registered, but \(shortcut) is not held (RegisterEventHotKey returned \(status))"
        case .link(let label):
            let actual = draft?.link?.label
            return actual == label ? nil : "link \(label ?? "none"), " + found(actual)
        case .added(let text):
            let actual = draft?.added
            return actual == text ? nil : "added \(text ?? "none"), " + found(actual)
        case .fetches(let n):
            return Links.fetches == n ? nil : "fetches \(n), found \(Links.fetches)"
        case .requests(let n):
            return DriveStub.count == n ? nil : "requests \(n), found \(DriveStub.count): \(DriveStub.served)"
        case .searchField(let shown):
            // The toolbar lives in the window's frame view, above the content.
            let actual = searchFieldShown(in: window.contentView?.superview)
            return actual == shown ? nil : "searchfield \(shown ? "shown" : "button"), found \(actual ? "shown" : "button")"
        case .width(let w):
            let actual = Int(window.contentLayoutRect.width.rounded())
            return actual == w ? nil : "width \(w), found \(actual)"
        case .alert(let message):
            let actual = Confirm.current?.messageText
            return actual == message ? nil : "alert \(message ?? "none"), " + found(actual)
        case .deleted(let n):
            let actual = model.count(.deleted, from: model.allItems()) ?? 0
            return actual == n ? nil : "deleted \(n), found \(actual)"
        case .opened(let url):
            let actual = Links.opened?.absoluteString
            return actual == url ? nil : "opened \(url ?? "none"), " + found(actual)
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
            let delegate = (responder as? NSTextView)?.delegate
            // The shortcut recorder is an NSSearchField too: ask for it first.
            let isRecorder = delegate.map { String(describing: type(of: $0)).contains("Recorder") } == true
            let actual = isRecorder ? "recorder" : delegate is NSSearchField ? "search"
                : responder is DraftNoteTextView ? "note"
                : fieldWindow is CapturePanel || responder is NSTextView && key is CapturePanel ? "panel"
                : delegate.map { String(describing: type(of: $0)).contains("Recorder") } == true ? "recorder"
                : responder is NSText ? (inPopover ? "popover" : "text")
                : name.contains("List") ? (inSidebar ? "sidebar" : "list") : name
            return actual == what ? nil : "focus \(what), found \(actual)"
        }
    }

    private static func describe(_ step: DriveStep) -> String {
        switch step {
        case .seed(let n): n.map { "seed \($0)" } ?? "seed"
        case .seedDemo: "seed demo"
        case .appearance(let a): "appearance \(a)"
        case .now(let y, let m, let d): "now \(y)-\(m)-\(d)"
        case .expect(let e): "expect \(e)"
        case .key(let p): "key " + (p.modifiers.map(\.rawValue).sorted() + [p.key]).joined(separator: "+")
        case .type(let t): "type \"\(t)\""
        case .wait(let s): "wait \(s)"
        case .shot(let p): "shot \(p)"
        case .menu: "menu"
        case .shotPanel(let p): "shot panel \(p)"
        case .shotWindow(let p): "shot window \(p)"
        case .hotkey: "hotkey"
        case .activate(let b): "activate \(b)"
        case .menuItem(let t): "menuitem \(t)"
        case .settingsReset: "settings reset"
        case .unhide: "unhide"
        case .paste(let t, let title): "paste \"\(t)\"" + (title.map { " title \"\($0)\"" } ?? "")
        case .clipboard(let link): "clipboard \(link ? "link" : "none")"
        case .size(let w, let h): "size \(w) \(h)"
        case .alert(let confirm): "alert \(confirm ? "confirm" : "cancel")"
        }
    }
}
/// Drive's stand-in for the web: every request is answered here, after a
/// short delay so the spinner shows. /redirect is a 302 to /login (a
/// login page); anything else is a page titled from its host and path.
nonisolated final class DriveStub: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var log: [String] = []
    static var served: [String] { lock.withLock { log } }
    static var count: Int { served.count }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else { return }
        Self.lock.withLock { Self.log.append(url.absoluteString) }
        DispatchQueue.global().asyncAfter(deadline: .now() + 1) { [self] in
            guard let client else { return }
            if url.path() == "/redirect", let target = URL(string: "https://\(url.host() ?? "x")/login") {
                let r = HTTPURLResponse(url: url, statusCode: 302, httpVersion: "HTTP/1.1", headerFields: ["Location": target.absoluteString])!
                client.urlProtocol(self, wasRedirectedTo: URLRequest(url: target), redirectResponse: r)
                return
            }
            let title = url.path() == "/login" ? "Sign in" : "Fetched \(url.host() ?? "")\(url.path())"
            let r = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "text/html; charset=utf-8"])!
            client.urlProtocol(self, didReceive: r, cacheStoragePolicy: .notAllowed)
            client.urlProtocol(self, didLoad: Data("<html><head><title>\(title)</title></head></html>".utf8))
            client.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() {}
}
#endif
