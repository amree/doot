import DootCore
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
    /// Settings > Appearance: "system", "light" or "dark" (`Appearance`).
    static let appearance = "appearance"
    /// Settings > Show count on Dock icon (`DockIcon`). Default on.
    static let showDockBadge = "showDockBadge"
    /// Settings > Alert me about tasks due today (`DueAlerts`). Default off.
    static let alertDueToday = "alertDueToday"
}

extension Appearance {
    /// What is stored, System by default.
    static var stored: Appearance {
        Appearance(stored: UserDefaults.standard.string(forKey: Prefs.appearance))
    }

    /// Every Doot window follows NSApp's appearance: the main window, the
    /// capture panel, popovers, Settings (as WorkedEnough does it).
    func apply() {
        NSApp.appearance = switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }

    /// The binding Settings and the View menu share: store, then apply.
    static func binding(_ raw: Binding<String>) -> Binding<Appearance> {
        Binding(get: { Appearance(stored: raw.wrappedValue) }, set: {
            raw.wrappedValue = $0.rawValue
            $0.apply()
        })
    }
}

/// Launch at login through `SMAppService.mainApp` (PLAN 3.3). The system owns
/// the state (System Settings > Login Items shows the same switch), so it is
/// read again when Settings opens and whenever Doot becomes active.
@Observable
final class LoginItem {
    static let shared = LoginItem()
    /// Registered, whether or not the user has approved it yet.
    private(set) var isOn = false
    /// Registered, but System Settings > Login Items has it switched off.
    private(set) var needsApproval = false
    /// Why the last change failed, shown under the switch.
    private(set) var error: String?
    @ObservationIgnored private var observer: NSObjectProtocol?

    /// Drive runs must never add a login item to the Mac they run on, so in
    /// drive mode the switch only flips this value.
    private let simulated: Bool = {
        #if DEBUG
        CommandLine.arguments.contains("--drive")
        #else
        false
        #endif
    }()

    private init() {
        refresh()
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { _ in MainActor.assumeIsolated { LoginItem.shared.refresh() } }
    }

    func refresh() {
        guard !simulated else { return }
        let status = SMAppService.mainApp.status
        isOn = status == .enabled || status == .requiresApproval
        needsApproval = status == .requiresApproval
    }

    func set(_ on: Bool) {
        error = nil
        if simulated {
            isOn = on
            return
        }
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            self.error = "Could not \(on ? "turn on" : "turn off") launch at login: \(error.localizedDescription)"
        }
        refresh()
    }
}

/// One pane (PLAN 8.4, canvas "Settings"): Appearance on one line, as
/// WorkedEnough has it, then the four rows. The window is titled "Doot
/// Settings" by the system's `Settings` scene.
struct SettingsView: View {
    @AppStorage(Prefs.fetchLinkTitles) private var fetchLinkTitles = true
    @AppStorage(Prefs.appearance) private var appearance = Appearance.system.rawValue
    @AppStorage(Prefs.showDockBadge) private var showDockBadge = true
    private let login = LoginItem.shared
    private let alerts = DueAlerts.shared

    var body: some View {
        Form {
            Picker("Appearance", selection: Appearance.binding($appearance)) {
                ForEach(Appearance.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            KeyboardShortcuts.Recorder("Capture shortcut", name: .capture)
            Toggle(isOn: Binding(get: { login.isOn }, set: { login.set($0) })) {
                Text("Launch at login")
                if login.needsApproval {
                    Text("Requires approval in System Settings > Login Items.")
                } else if let error = login.error {
                    Text(error)
                }
            }
            if login.needsApproval {
                Button("Open Login Items Settings…") { SMAppService.openSystemSettingsLoginItems() }
            }
            Toggle(isOn: $fetchLinkTitles) {
                Text("Fetch link titles")
                Text("Titles are fetched directly from the link’s site. Turn off to keep Doot fully offline.")
            }
            Toggle(isOn: DockIcon.binding($showDockBadge)) {
                Text("Show count on Dock icon")
                Text("The number Today shows in the sidebar.")
            }
            Toggle(isOn: Binding(get: { alerts.isOn }, set: { alerts.set($0) })) {
                Text("Alert me about tasks due today")
                Text(alerts.isOn && alerts.isDenied
                    ? "Allow notifications for Doot in System Settings > Notifications."
                    : "Once a day, when you first open your Mac. Doot has to be running.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize()
        .onAppear {
            login.refresh()
            alerts.refresh()
        }
    }
}

/// Doot > Launch at Login, Fetch Link Titles, Show Count on Dock Icon and Alert About Tasks Due Today: the keyboard path to the
/// switches, which are not in the default Tab loop (RESEARCH Part 2, 4).
struct SettingsCommands: Commands {
    @AppStorage(Prefs.fetchLinkTitles) private var fetchLinkTitles = true
    @AppStorage(Prefs.showDockBadge) private var showDockBadge = true
    @AppStorage(Prefs.appearance) private var appearance = Appearance.system.rawValue

    var body: some Commands {
        // After Settings…, before Services (HIG app menu order). On macOS 27
        // `after: .appSettings` put them above Settings….
        CommandGroup(before: .systemServices) {
            Toggle("Launch at Login", isOn: Binding(get: { LoginItem.shared.isOn }, set: { LoginItem.shared.set($0) }))
            Toggle("Fetch Link Titles", isOn: $fetchLinkTitles)
            Toggle("Show Count on Dock Icon", isOn: DockIcon.binding($showDockBadge))
            Toggle("Alert About Tasks Due Today", isOn: Binding(get: { DueAlerts.shared.isOn }, set: { DueAlerts.shared.set($0) }))
        }
        // View > Appearance: the keyboard path to the setting (M6-EXTRAS).
        CommandGroup(after: .sidebar) {
            Picker("Appearance", selection: Appearance.binding($appearance)) {
                ForEach(Appearance.allCases, id: \.self) { Text($0.title).tag($0) }
            }
        }
    }
}
