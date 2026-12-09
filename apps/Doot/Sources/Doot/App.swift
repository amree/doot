import AppKit
import KeyboardShortcuts
import SwiftData
import SwiftUI

extension KeyboardShortcuts.Name {
    /// The global capture hotkey. Its default and the panel arrive in M3.
    static let capture = Self("capture")
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // The unbundled `make run` binary starts as a background process with
        // no Dock icon or menu bar. A no-op inside the real .app.
        NSApp.setActivationPolicy(.regular)
    }

    // Closing the window must not quit: the capture hotkey has to keep working.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

@main
struct DootApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("Doot", id: "main") {
            MainView()
        }
        .defaultSize(width: 900, height: 600)
        .modelContainer(Store.container)
    }
}
