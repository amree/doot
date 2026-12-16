import AppKit
import DootCore
import Observation
import UserNotifications

/// The notification about tasks due today, once a day (`DueAlert` decides;
/// DECISIONS 2026-12-16). Checked at launch, on wake (the display's too), on
/// unlock and once permission is given, never at midnight: working late would
/// use up the morning's alert. Off until switched on, which is when macOS
/// asks for permission.
@Observable
final class DueAlerts: NSObject {
    static let shared = DueAlerts()

    /// The switch in Settings and the Doot menu.
    private(set) var isOn: Bool = {
        // Drive starts with it off, whatever this Mac has stored.
        #if DEBUG
        if CommandLine.arguments.contains("--drive") { return false }
        #endif
        return UserDefaults.standard.bool(forKey: Prefs.alertDueToday)
    }()
    /// System Settings > Notifications has Doot switched off.
    private(set) var isDenied = false
    /// Brings the main window back after ⌘W (set by the menu commands).
    @ObservationIgnored var openMainWindow: (() -> Void)?

    /// nil until `start`: drive and snapshots never start it, so there the
    /// switch only flips its value.
    @ObservationIgnored private var model: ListModel?
    @ObservationIgnored private var checking = false
    private static let requestID = "due-today"
    private static let lastAlertKey = "lastDueAlertDay"

    func start(_ model: ListModel) {
        // `current()` raises outside a real .app (the `make run` binary).
        guard Bundle.main.bundleURL.pathExtension == "app" else { return }
        self.model = model
        UNUserNotificationCenter.current().delegate = self
        // The display's wake too: a Mac that never sleeps or locks has no other.
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(opened), name: name, object: nil)
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(refresh), name: NSApplication.didBecomeActiveNotification, object: nil)
        // Undocumented but long-standing. Without it an alert due while the
        // screen is locked waits for the next wake or launch.
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(unlocked), name: Notification.Name("com.apple.screenIsUnlocked"), object: nil,
            suspensionBehavior: .deliverImmediately)
        opened()
    }

    /// The switch. On: asks for permission (macOS asks only the first time),
    /// then today's alert comes at once if it has not been given.
    func set(_ on: Bool) {
        isOn = on
        guard model != nil else { return }
        UserDefaults.standard.set(on, forKey: Prefs.alertDueToday)
        guard on else { return }
        Task {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
            await check()
        }
    }

    /// Re-reads the permission, when Settings opens and when Doot comes to
    /// the front. Just allowed in System Settings: the alert that was held back.
    @objc func refresh() {
        guard model != nil, isOn else { return }
        Task {
            let wasDenied = isDenied
            if await isAllowed(), wasDenied { await check() }
        }
    }

    @objc private func opened() {
        // Behind the lock screen the banner would be gone before anyone is
        // there; the unlock checks again.
        if !Self.screenIsLocked { Task { await check() } }
    }

    /// Not asking for the lock state, which may lag behind the notification.
    @objc private func unlocked() {
        Task { await check() }
    }

    private func isAllowed() async -> Bool {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        isDenied = status == .denied
        return status == .authorized
    }

    private func check() async {
        // Wake and unlock arrive together: one check at a time.
        guard isOn, let model, !checking else { return }
        checking = true
        defer { checking = false }
        guard await isAllowed() else { return }
        let today = CalendarDay(model.now(), calendar: model.calendar)
        let last = CalendarDay(rawValue: UserDefaults.standard.integer(forKey: Self.lastAlertKey))
        guard let alert = DueAlert.next(model.allItems().map(\.record), today: today, lastAlert: last) else {
            // An earlier day's "due today" is no longer true.
            if last != today { UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [Self.requestID]) }
            return
        }
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.body
        do {
            // One identifier: a new day's alert replaces the old one.
            try await UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: Self.requestID, content: content, trigger: nil))
            UserDefaults.standard.set(today.rawValue, forKey: Self.lastAlertKey)
        } catch {
            print("Doot: due alert failed: \(error)")
        }
    }

    private static var screenIsLocked: Bool {
        (CGSessionCopyCurrentDictionary() as? [String: Any])?["CGSSessionScreenIsLocked"] as? Bool ?? false
    }

    private func showToday() {
        openMainWindow?()
        NSApp.activate()
        model?.showFromMenu(.today)
    }
}

/// The system may call these off the main thread.
extension DueAlerts: UNUserNotificationCenterDelegate {
    /// Doot in front: show the banner all the same.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .list])
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler done: @escaping () -> Void) {
        let clicked = response.actionIdentifier == UNNotificationDefaultActionIdentifier
        done()
        guard clicked else { return }
        DispatchQueue.main.async { DueAlerts.shared.showToday() }
    }
}
