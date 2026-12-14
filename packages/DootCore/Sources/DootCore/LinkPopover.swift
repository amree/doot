import Foundation

public extension LinkRules {
    /// A link typed into the link popover: the whole field, trimmed, as one
    /// link with an allowed scheme (`link`, the paste rule: http and https
    /// with a dotted host, `message:` and `slack:`). nil otherwise; a bare
    /// "example.com" is not guessed at (no such rule for pastes either).
    static func typed(_ text: String) -> URL? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.contains(where: \.isWhitespace) else { return nil }
        return link(t)
    }

    /// The fetched page's own title, when it passes the rules a pasted
    /// link's does (2xx, no login page or login title), else nil: never the
    /// host fallback, which the popover does not offer.
    static func pageTitle(_ url: URL, _ fetch: LinkFetch?) -> String? {
        guard let fetch, let title = fetch.html.flatMap(pageTitle(html:)).flatMap(clean),
              (200..<300).contains(fetch.status ?? 200), !isLoginTitle(title),
              !isLoginRedirect(requested: url, final: fetch.finalURL) else { return nil }
        return title
    }
}

/// The link popover (PLAN, Properties; DECISIONS 2026-12-14): one field with
/// the task's link, Return saves it, an emptied field removes it, Esc
/// cancels (the view's part). With Fetch Link Titles on, the page's title is
/// offered as "Use title: …", which saves the link and renames the task in
/// one step. Setting a link never renames a task by itself.
public struct LinkPopoverState: Equatable, Sendable {
    public private(set) var text: String
    /// The task's link and title when the popover opened.
    public let current: URL?
    public let title: String
    /// Shown under the field after Return on text that is not a link.
    public private(set) var message: String?
    /// The page title to offer, for `offerURL`.
    public private(set) var offer: String?
    private var offerURL: URL?
    /// The fetch under way, if any.
    public private(set) var fetching: Fetch?

    public struct Fetch: Equatable, Sendable {
        public let id: UUID
        public let url: URL
    }

    public static let invalidMessage = "Not a link. Use a full one, like https://example.com."

    public init(current: URL?, title: String) {
        (self.current, self.title) = (current, title)
        text = current?.absoluteString ?? ""
    }

    /// The link the field holds now, if it is one.
    public var url: URL? { LinkRules.typed(text) }

    /// Every edit of the field. The offer stays only while the field still
    /// means its link.
    public mutating func setText(_ new: String) {
        text = new
        message = nil
        if url != offerURL { offer = nil }
    }

    /// Asked after the field settles: a fetch to start, if titles are
    /// fetched, the field is a public web link and it was not asked already.
    public mutating func fetchRequest(enabled: Bool, id: UUID = UUID()) -> Fetch? {
        guard let url, url != offerURL, url != fetching?.url, LinkFetch.shouldFetch(url, enabled: enabled) else { return nil }
        fetching = Fetch(id: id, url: url)
        return fetching
    }

    /// A fetch came back: a page title the rules accept, unlike the task's
    /// own, is offered while the field still holds that link.
    public mutating func fetched(_ request: Fetch, _ result: LinkFetch?) {
        guard request == fetching else { return }
        fetching = nil
        offerURL = request.url
        let page = LinkRules.pageTitle(request.url, result)
        offer = page != title && url == request.url ? page : nil
    }

    public enum Submit: Equatable, Sendable {
        /// Store this link (nil: remove it), and rename the task to `title` if set.
        case save(URL?, title: String?)
        /// Nothing changed: just close.
        case close
        /// Not a link: the message shows, the popover stays.
        case invalid
    }

    /// Return. An empty field removes the link.
    public mutating func submit() -> Submit {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return current == nil ? .close : .save(nil, title: nil)
        }
        guard let url else {
            message = Self.invalidMessage
            return .invalid
        }
        return url == current ? .close : .save(url, title: nil)
    }

    /// "Use title: …": the field's link and the offered title, one step.
    public func useTitle() -> Submit {
        guard let offer, let url, url == offerURL else { return .close }
        return .save(url, title: offer)
    }

    /// "Remove Link" (shown when the task has one).
    public func remove() -> Submit { current == nil ? .close : .save(nil, title: nil) }
}
