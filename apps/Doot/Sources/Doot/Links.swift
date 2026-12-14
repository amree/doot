import AppKit
import DootCore

/// The app's side of links: starting a title fetch (the rules are
/// `CaptureDraft` and `LinkFetch`'s in DootCore) and opening a link.
enum Links {
    /// The one fetcher. Drive swaps in a session whose stub `URLProtocol`
    /// serves fixtures, so a drive run never reaches the network.
    static var fetcher: any LinkFetching = SessionLinkFetcher()

    /// Settings > Fetch Link Titles, on unless turned off (PLAN 5).
    static var fetchEnabled: Bool {
        UserDefaults.standard.object(forKey: Prefs.fetchLinkTitles) as? Bool ?? true
    }

    #if DEBUG
    /// Fetches started since launch, for drive's `expect fetches`.
    static var fetches = 0
    /// The last link `open` was asked to open, for drive's `expect opened`;
    /// in drive mode nothing is opened for real.
    static var opened: URL?
    static var simulateOpen = false
    #endif

    /// Fetches the page for `request` and hands the result back on the main actor.
    static func start(_ request: CaptureDraft.FetchRequest?,
                      then done: @escaping @MainActor (CaptureDraft.FetchRequest, LinkFetch?) -> Void) {
        guard let request else { return }
        #if DEBUG
        fetches += 1
        #endif
        let fetcher = fetcher
        Task { @MainActor in
            done(request, await fetcher.fetch(request.url))
        }
    }

    /// The link popover's title fetch (`LinkPopoverState.fetchRequest`).
    static func fetch(_ url: URL) async -> LinkFetch? {
        #if DEBUG
        fetches += 1
        #endif
        return await fetcher.fetch(url)
    }

    /// ⌘O, Open Link, O on the list, the popover's Open. Only the link schemes Doot
    /// stores are opened.
    static func open(_ urls: [URL]) {
        for url in urls where LinkRules.canOpen(url) {
            #if DEBUG
            opened = url
            if simulateOpen { continue }
            #endif
            NSWorkspace.shared.open(url)
        }
    }
}
