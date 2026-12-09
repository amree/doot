import KeyboardShortcuts
import ServiceManagement
import SwiftUI

extension KeyboardShortcuts.Name {
    /// The global capture hotkey. ⌥Space, not the plan's ⌃⌥Space: on this
    /// Mac ⌃⌥Space is the system's "Select next source in Input menu"
    /// (DECISIONS, M3). Changeable in Settings.
    static let capture = Self("capture", initial: .init(.space, modifiers: [.option]))
}

enum Prefs {
    /// Fetch link titles over the network (PLAN 5); read by M5. Default on.
    static let fetchLinkTitles = "fetchLinkTitles"
}

/// Launch at login through `SMAppService.mainApp` (PLAN 3.3). The system owns
/// the state (System Settings > Login Items shows the same switch), so it is
/// read again whenever Settings opens.
@Observable
final class LoginItem {
    static let shared = LoginItem()
    private(set) var isOn = false

    /// Drive runs must never add a login item to the Mac they run on, so in
    /// drive mode the switch only flips this value.
    private let simulated: Bool = {
        #if DEBUG
        CommandLine.arguments.contains("--drive")
        #else
        false
        #endif
    }()

    private init() { refresh() }

    func refresh() {
        guard !simulated else { return }
        // Registered but waiting for approval in System Settings still reads as on.
        isOn = [.enabled, .requiresApproval].contains(SMAppService.mainApp.status)
    }

    func set(_ on: Bool) {
        if simulated {
            isOn = on
            return
        }
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            print("Doot: launch at login: \(error)")
        }
        refresh()
    }
}

/// One pane, three rows (PLAN 8.4, canvas "Settings"). The window is titled
/// "Doot Settings" by the system's `Settings` scene.
struct SettingsView: View {
    @AppStorage(Prefs.fetchLinkTitles) private var fetchLinkTitles = true
    private let login = LoginItem.shared

    var body: some View {
        Form {
            KeyboardShortcuts.Recorder("Capture shortcut", name: .capture)
            Toggle("Launch at login", isOn: Binding(get: { login.isOn }, set: { login.set($0) }))
            Toggle(isOn: $fetchLinkTitles) {
                Text("Fetch link titles")
                Text("Titles are fetched directly from the link’s site. Turn off to keep Doot fully offline.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize()
        .onAppear { login.refresh() }
    }
}

/// Doot > Launch at Login and Fetch Link Titles: the keyboard path to the two
/// switches, which are not in the default Tab loop (RESEARCH Part 2, 4).
struct SettingsCommands: Commands {
    @AppStorage(Prefs.fetchLinkTitles) private var fetchLinkTitles = true

    var body: some Commands {
        // After Settings…, before Services (HIG app menu order). On macOS 27
        // `after: .appSettings` put them above Settings….
        CommandGroup(before: .systemServices) {
            Toggle("Launch at Login", isOn: Binding(get: { LoginItem.shared.isOn }, set: { LoginItem.shared.set($0) }))
            Toggle("Fetch Link Titles", isOn: $fetchLinkTitles)
        }
    }
}
