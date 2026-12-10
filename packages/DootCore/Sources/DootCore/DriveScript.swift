import Foundation

/// The debug-only `--drive <script>` mode: one step per line.
///
///     # comment
///     seed                 insert the sample tasks
///     seed 30              insert 30 numbered tasks ("Task 1" …)
///     seed demo            insert the store screenshots' demo tasks (neutral hosts only)
///     key cmd+n            one key press; modifiers cmd, shift, opt, ctrl
///     type Buy milk        types each character as a key press
///     wait 0.5             seconds
///     shot path.png        screenshot of the main window
///     menu                 print the main menu: titles, shortcuts, enabled
///     appearance light     force the app's appearance: light, dark or system
///     now 2026-12-11       move the clock to 9:00 that day and send the
///                          day-change notification (midnight refresh)
///     shot panel path.png  screenshot of the screen around the capture panel
///     shot window path.png screenshot of the key window (Settings)
///     hotkey               call what the capture hotkey calls (toggle the panel)
///     activate com.apple.finder   make another app frontmost
///     menuitem Fetch Link Titles  choose a main-menu item by its title
///     unhide               unhide Doot, as a click on its Dock icon does
///     settings reset       the capture shortcut, Fetch Link Titles and Launch
///                          at Login back to their defaults
///     paste <text> | <title>   paste into the focused draft field as ⌘V
///                          does, without the pasteboard; the optional title
///                          is what the clipboard would have carried
///     clipboard link       pretend a link is on the clipboard (or: none), for
///                          the panel's hint; the pasteboard is never read
///     size 720 500         resize the main window to this content size (top left kept)
///     expect …             check the state; a mismatch exits non-zero (`Expectation`)
public enum DriveStep: Equatable, Sendable {
    case seed(count: Int?)
    case seedDemo
    case key(KeyPress)
    case type(String)
    case wait(Double)
    case shot(String)
    case menu
    case appearance(String)
    /// `now 2026-12-11`: year, month, day.
    case now(year: Int, month: Int, day: Int)
    case expect(Expectation)
    case shotPanel(String)
    case shotWindow(String)
    case hotkey
    case activate(String)
    case menuItem(String)
    case settingsReset
    case unhide
    case paste(String, title: String?)
    case clipboard(Bool)
    case size(width: Int, height: Int)
    /// `alert confirm` / `alert cancel`: press the confirmation's destructive
    /// button or Cancel (`expect alert` reads it first).
    case alert(confirm: Bool)

    /// `expect` lines. Titles may be quoted; `none` means nothing.
    public enum Expectation: Equatable, Sendable {
        /// `expect count 3`: rows in the list.
        case count(Int)
        /// `expect selected "Call the bank"` or `expect selected none`: the only selected row.
        case selected(String?)
        /// `expect done "X"`, `expect todo "X"`: a row with this title and status.
        case status(String, Status)
        /// `expect missing "X"`: no row has this title.
        case missing(String)
        /// `expect editing "draft"` or `expect editing none`: the open row's draft.
        case editing(String?)
        /// `expect undo "Undo Delete Task"` or `expect undo none`: the Edit menu's undo title.
        case undo(String?)
        /// `expect focus text`, `list` or `popover` (its text field): what has keyboard focus.
        case focus(String)
        /// `expect view "Upcoming"`: the view shown.
        case view(String)
        /// `expect due "X" 2026-12-11` or `expect due "X" none`: a row's due date.
        case due(String, String?)
        /// `expect sections "In progress | Overdue | Today"`: the headers, top to bottom.
        case sections(String)
        /// `expect counts 3 4 10`: sidebar counts, Inbox, Today and Upcoming.
        case counts([Int])
        /// `expect popover open` or `expect popover closed`: the date popover.
        case popover(Bool)
        /// `expect panel open` or `expect panel closed`: the capture panel.
        case panel(Bool)
        /// `expect capture "Buy milk"` or `expect capture none` (closed): the panel's text.
        case capture(String?)
        /// `expect chip "Fri 11 Dec"` or `expect chip none`: the panel's date chip.
        case chip(String?)
        /// `expect hints "↩ Save | Esc Discard"`: the panel's footer hints, left to right.
        case hints(String)
        /// `expect active yes` or `expect active no`: whether Doot is the frontmost app.
        case active(Bool)
        /// `expect shortcut "⌥Space"` or `expect shortcut none`: the capture hotkey as stored.
        case shortcut(String?)
        /// `expect setting fetch on`, `expect setting login off`: the Settings switches.
        case setting(String, Bool)
        /// `expect window "Doot Settings"`: the key window's title.
        case window(String)
        /// `expect appearance dark` (light, system): Settings > Appearance as
        /// stored, and the app's appearance.
        case appearance(String)
        /// `expect note "Ask for Dev"` or `expect note none`: the panel's or
        /// the open card's note (none when neither is open).
        case note(String?)
        /// `expect mainwindow shown` or `hidden`: the main window is on screen (and Doot not hidden).
        case mainWindow(Bool)
        /// `expect hotkey registered`: the capture hotkey's handler is registered
        /// and its shortcut is held as a system hotkey by this process.
        case hotkeyRegistered
        /// `expect link "linear.app/…/ENG-482"` or `none`: the draft's link chip.
        case link(String?)
        /// `expect added "X"` or `none`: the draft's "Added: …" line.
        case added(String?)
        /// `expect fetches 1`: link fetches started since launch.
        case fetches(Int)
        /// `expect requests 2`: HTTP requests the stub served (redirects count).
        case requests(Int)
        /// `expect opened "https://…"` or `none`: the last link Open Link opened.
        case opened(String?)
        /// `expect searchfield shown` or `button`: the toolbar's search item
        /// is the field, or the collapsed magnifying-glass button.
        case searchField(Bool)
        /// `expect width 660`: the main window's content width, in points.
        case width(Int)
        /// The confirmation alert on screen, by its message (nil: none).
        case alert(String?)
        /// Tasks in Recently Deleted.
        case deleted(Int)
    }

    public struct KeyPress: Equatable, Sendable {
        public enum Modifier: String, CaseIterable, Sendable { case cmd, shift, opt, ctrl }
        public var modifiers: Set<Modifier>
        /// A named key (`DriveStep.namedKeys`) or a single character.
        public var key: String

        public init(modifiers: Set<Modifier>, key: String) {
            self.modifiers = modifiers
            self.key = key
        }
    }

    public static let namedKeys: Set<String> = ["return", "esc", "space", "delete", "tab", "up", "down", "left", "right"]

    public struct ParseError: Error, Equatable, CustomStringConvertible {
        public let line: Int
        public let text: String
        public var description: String { "line \(line): cannot read \"\(text)\"" }
    }

    public static func parse(_ script: String) throws -> [DriveStep] {
        var steps: [DriveStep] = []
        for (n, raw) in script.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let word = line.prefix { $0 != " " }
            let rest = line.dropFirst(word.count).trimmingCharacters(in: .whitespaces)
            let fail = ParseError(line: n + 1, text: line)
            switch (word, rest.isEmpty) {
            case ("seed", true): steps.append(.seed(count: nil))
            case ("seed", false) where rest == "demo": steps.append(.seedDemo)
            case ("seed", false):
                guard let n = Int(rest), n > 0 else { throw fail }
                steps.append(.seed(count: n))
            case ("menu", true): steps.append(.menu)
            case ("appearance", false):
                guard ["light", "dark", "system"].contains(rest) else { throw fail }
                steps.append(.appearance(rest))
            case ("now", false):
                let parts = rest.split(separator: "-").compactMap { Int($0) }
                guard parts.count == 3 else { throw fail }
                steps.append(.now(year: parts[0], month: parts[1], day: parts[2]))
            case ("expect", false):
                guard let e = expectation(rest) else { throw fail }
                steps.append(.expect(e))
            case ("type", false): steps.append(.type(String(raw.trimmingCharacters(in: .whitespaces).dropFirst(5))))
            case ("shot", false):
                if rest.hasPrefix("panel ") { steps.append(.shotPanel(String(rest.dropFirst(6)))) }
                else if rest.hasPrefix("window ") { steps.append(.shotWindow(String(rest.dropFirst(7)))) }
                else { steps.append(.shot(rest)) }
            case ("hotkey", true): steps.append(.hotkey)
            case ("unhide", true): steps.append(.unhide)
            case ("activate", false): steps.append(.activate(rest))
            case ("menuitem", false): steps.append(.menuItem(rest))
            case ("paste", false):
                let parts = rest.components(separatedBy: " | ")
                guard parts.count <= 2 else { throw fail }
                steps.append(.paste(parts[0], title: parts.count == 2 ? parts[1] : nil))
            case ("clipboard", false):
                guard ["link", "none"].contains(rest) else { throw fail }
                steps.append(.clipboard(rest == "link"))
            case ("settings", false):
                guard rest == "reset" else { throw fail }
                steps.append(.settingsReset)
            case ("size", false):
                let n = rest.split(separator: " ").compactMap { Int($0) }
                guard n.count == 2, rest.split(separator: " ").count == 2 else { throw fail }
                steps.append(.size(width: n[0], height: n[1]))
            case ("alert", false):
                guard ["confirm", "cancel"].contains(rest) else { throw fail }
                steps.append(.alert(confirm: rest == "confirm"))
            case ("wait", false):
                guard let s = Double(rest), s >= 0 else { throw fail }
                steps.append(.wait(s))
            case ("key", false):
                guard let press = keyPress(rest) else { throw fail }
                steps.append(.key(press))
            default: throw fail
            }
        }
        return steps
    }

    static func expectation(_ text: String) -> Expectation? {
        let word = text.prefix { $0 != " " }
        var arg = text.dropFirst(word.count).trimmingCharacters(in: .whitespaces)
        guard !arg.isEmpty else { return nil }
        if word == "due" {
            // A quoted title, then a date or none.
            guard arg.hasPrefix("\""), let close = arg.dropFirst().firstIndex(of: "\"") else { return nil }
            let title = String(arg[arg.index(after: arg.startIndex)..<close])
            let date = arg[arg.index(after: close)...].trimmingCharacters(in: .whitespaces)
            guard date == "none" || date.split(separator: "-").count == 3 else { return nil }
            return .due(title, date == "none" ? nil : date)
        }
        if arg.count >= 2, arg.hasPrefix("\""), arg.hasSuffix("\"") { arg = String(arg.dropFirst().dropLast()) }
        let optional: String? = arg == "none" ? nil : arg
        switch word {
        case "count": return Int(arg).map(Expectation.count)
        case "selected": return .selected(optional)
        case "done": return .status(arg, .done)
        case "todo": return .status(arg, .todo)
        case "inprogress": return .status(arg, .inProgress)
        case "view": return .view(arg)
        case "sections": return .sections(arg)
        case "counts":
            let n = arg.split(separator: " ").map { Int($0) }
            return n.contains(nil) ? nil : .counts(n.compactMap { $0 })
        case "popover": return ["open", "closed"].contains(arg) ? .popover(arg == "open") : nil
        case "missing": return .missing(arg)
        case "editing": return .editing(optional)
        case "undo": return .undo(optional)
        case "focus": return ["text", "list", "popover", "sidebar", "panel", "recorder", "search", "note"].contains(arg) ? .focus(arg) : nil
        case "panel": return ["open", "closed"].contains(arg) ? .panel(arg == "open") : nil
        case "capture": return .capture(optional)
        case "chip": return .chip(optional)
        case "hints": return .hints(arg)
        case "active": return ["yes", "no"].contains(arg) ? .active(arg == "yes") : nil
        case "shortcut": return .shortcut(optional)
        case "window": return .window(arg)
        case "mainwindow": return ["shown", "hidden"].contains(arg) ? .mainWindow(arg == "shown") : nil
        case "hotkey": return arg == "registered" ? .hotkeyRegistered : nil
        case "link": return .link(optional)
        case "added": return .added(optional)
        case "fetches": return Int(arg).map(Expectation.fetches)
        case "requests": return Int(arg).map(Expectation.requests)
        case "opened": return .opened(optional)
        case "searchfield": return ["shown", "button"].contains(arg) ? .searchField(arg == "shown") : nil
        case "width": return Int(arg).map(Expectation.width)
        case "alert": return .alert(optional)
        case "deleted": return Int(arg).map(Expectation.deleted)
        case "note": return .note(optional)
        case "appearance": return ["system", "light", "dark"].contains(arg) ? .appearance(arg) : nil
        case "setting":
            let parts = arg.split(separator: " ").map(String.init)
            guard parts.count == 2, ["fetch", "login"].contains(parts[0]), ["on", "off"].contains(parts[1]) else { return nil }
            return .setting(parts[0], parts[1] == "on")
        default: return nil
        }
    }

    /// `cmd+shift+z` → modifiers {cmd, shift}, key "z". Keys are lowercased.
    static func keyPress(_ spec: String) -> KeyPress? {
        var parts = spec.lowercased().split(separator: "+").map(String.init)
        guard let key = parts.popLast(), key.count == 1 || namedKeys.contains(key) else { return nil }
        var mods: Set<KeyPress.Modifier> = []
        for p in parts {
            guard let m = KeyPress.Modifier(rawValue: p) else { return nil }
            mods.insert(m)
        }
        return KeyPress(modifiers: mods, key: key)
    }
}
