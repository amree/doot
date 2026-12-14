import AppKit
import DootCore
import SwiftUI

/// The link popover (the property standard, DECISIONS 2026-12-14): the URL
/// field, focused with its text selected; Return saves, Esc cancels, an
/// emptied field removes the link. Remove Link, Open, Get Page Title, and
/// "Use title: …" when the page's title was fetched. The page is fetched only
/// for a link pasted into the field or on Get Page Title (the privacy
/// promise), never on opening or while typing. The rules are `LinkPopoverState`'s.
struct LinkPopover: View {
    let model: ListModel
    @State private var state: LinkPopoverState
    @FocusState private var focused: Bool

    init(model: ListModel) {
        self.model = model
        let item = model.allItems().first { $0.id == model.linkPopoverID }
        _state = State(initialValue: LinkPopoverState(current: item?.url, title: item?.title ?? ""))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("https://…", text: Binding(get: { state.text }, set: { if state.setText($0) { fetchTitle() } }))
                .textFieldStyle(.roundedBorder)
                .focused($focused)
                .accessibilityLabel("Link")
                .onSubmit { finish(state.submit()) }
            if let message = state.message {
                Text(message).font(.caption).foregroundStyle(Color.overdue)
            }
            if let offer = state.offer {
                Button { finish(state.useTitle()) } label: {
                    Text("Use title: \(offer)").lineLimit(2).multilineTextAlignment(.leading)
                }
                .help("Rename the task to the page's title")
                .accessibilityLabel("Use title, \(offer)")
            } else if state.fetching != nil {
                Text("Looking for the page's title…").font(.caption).foregroundStyle(Color.metadata)
            } else if state.canFetch(enabled: Links.fetchEnabled) {
                Button("Get Page Title") { fetchTitle() }
                    .help("Fetch this page's title (HTML only, no cookies)")
            }
            HStack {
                if state.current != nil {
                    Button("Remove Link") { finish(state.remove()) }
                }
                Spacer()
                Button("Open") { state.url.map { Links.open([$0]) } }
                    .disabled(state.url == nil)
                    .help("Open the link in its app")
            }
        }
        .padding(10)
        .frame(width: 320)
        .onExitCommand { model.linkPopoverID = nil }
        // Focus set as the popover appears is often dropped; set it once on
        // screen. The text is selected, so typing replaces it.
        .task {
            await Task.yield()
            focused = true
            DispatchQueue.main.async { NSApp.keyWindow?.firstResponder.flatMap { $0 as? NSTextView }?.selectAll(nil) }
        }
    }

    /// After a paste or Get Page Title, with Fetch Link Titles on.
    private func fetchTitle() {
        guard let request = state.fetchRequest(enabled: Links.fetchEnabled) else { return }
        Task { @MainActor in state.fetched(request, await Links.fetch(request.url)) }
    }

    private func finish(_ submit: LinkPopoverState.Submit) {
        switch submit {
        case .save(let url, let title): model.setLink(url, title: title)
        case .close: model.linkPopoverID = nil
        case .invalid: NSSound.beep()
        }
    }
}
