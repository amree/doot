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
    /// Store this link (nil removes it), renaming to the title if given.
    let save: (URL?, String?) -> Void
    let close: () -> Void
    /// A saved task's popover offers its page title; a new task's draft
    /// takes its title by the paste rule instead (`CaptureDraft.setLink`).
    var offersTitle = true
    @State private var state: LinkPopoverState
    /// The URL field, focused with its text selected once on screen.
    @State private var field: NSTextField?
    /// The title fetch under way: cancelled when the popover closes.
    @State private var fetch: Task<Void, Never>?

    /// The window's: a saved task, or a ⌘N card's draft (its link pill).
    init(model: ListModel) {
        if let draft = model.state.editor?.draft, model.linkPopoverID == model.editingID {
            self.init(current: draft.link?.url, title: draft.text, offersTitle: false,
                      save: { url, _ in model.setDraftLink(url) }, close: { model.linkPopoverID = nil })
        } else {
            let item = model.allItems().first { $0.id == model.linkPopoverID }
            self.init(current: item?.url, title: item?.title ?? "", save: { model.setLink($0, title: $1) },
                      close: { model.linkPopoverID = nil })
        }
    }

    /// Any owner: the capture panel's draft too.
    init(current: URL?, title: String, offersTitle: Bool = true, save: @escaping (URL?, String?) -> Void,
         close: @escaping () -> Void) {
        (self.save, self.close, self.offersTitle) = (save, close, offersTitle)
        _state = State(initialValue: LinkPopoverState(current: current, title: title))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // The draft field: its editor knows a paste action (⌘V, Edit >
            // Paste, right-click, a drop), the only edit that fetches. The
            // field's link's icon beside it.
            HStack(spacing: 6) {
                LinkIcon(url: state.url, size: 12).foregroundStyle(Color.metadata)
                DraftField(text: state.text, label: "Link", font: .systemFont(ofSize: 13), actions: DraftFieldActions(
                    text: { state.setText($0) },
                    paste: { _, after, _ in if state.paste(after), offersTitle { fetchTitle() } },
                    submit: { _ in finish(state.submit()) },
                    cancel: { close() },
                    removeChip: {}), plain: true, placeholder: "https://…", made: { f in DispatchQueue.main.async { field = f } })
                    .padding(.horizontal, 6)
                    .frame(height: 24)
                    .background(RoundedRectangle(cornerRadius: 6).strokeBorder(.separator))
            }
            if let message = state.message {
                Text(message).font(.caption).foregroundStyle(Color.overdue)
            }
            if !offersTitle {
                EmptyView()
            } else if let offer = state.offer {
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
            // The popover's keys (user request 2026-12-15).
            HStack(spacing: 12) {
                KeyHint(keys: ["↩"], label: "Save")
                KeyHint(keys: ["Esc"], label: "Close")
            }
        }
        .padding(10)
        .frame(width: 320)
        .onExitCommand { close() }
        // Focus set as the popover appears is often dropped; set it once on
        // screen. The text is selected, so typing replaces it.
        .task {
            // The field and its window arrive a moment after the popover.
            for _ in 0..<20 {
                if let field, let window = field.window {
                    window.makeFirstResponder(field)
                    field.currentEditor()?.selectAll(nil)
                    return
                }
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
        .onDisappear { fetch?.cancel() }
    }

    /// After a paste or Get Page Title, with Fetch Link Titles on.
    private func fetchTitle() {
        guard let request = state.fetchRequest(enabled: Links.fetchEnabled) else { return }
        fetch?.cancel()
        fetch = Task { @MainActor in
            let result = await Links.fetch(request.url)
            state.fetched(request, Task.isCancelled ? nil : result)
        }
    }

    private func finish(_ submit: LinkPopoverState.Submit) {
        switch submit {
        case .save(let url, let title): save(url, title)
        case .close: close()
        case .invalid: NSSound.beep()
        }
    }
}
