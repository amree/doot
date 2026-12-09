import SwiftUI

struct MainView: View {
    // One view until M2 adds the rest of the sidebar.
    @State private var selection: String? = "Inbox"

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Label("Inbox", systemImage: "tray").tag("Inbox")
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            ContentUnavailableView(
                "Inbox is empty",
                systemImage: "tray",
                description: Text("Tasks without a date land here.")
            )
            .navigationTitle("Inbox")
        }
        .frame(minWidth: 640, minHeight: 400)
    }
}
