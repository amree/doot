import Foundation

/// The service a link belongs to, for its icon (user decision 2026-12-14):
/// GitHub, Basecamp, Google Docs, Sheets and Slides, Linear and Slack. Read
/// from the link's host and path only; the icons are bundled, never fetched
/// (the privacy promise: no images are loaded). Exact host or any subdomain
/// (www.github.com, files.slack.com), so "evilgithub.com" is nobody's.
public enum LinkService: String, CaseIterable, Sendable {
    case github, basecamp, googleDocs, googleSheets, googleSlides, linear, slack

    public static func of(_ url: URL?) -> LinkService? {
        guard let url, let scheme = url.scheme?.lowercased() else { return nil }
        if scheme == "slack" { return .slack }
        guard scheme == "http" || scheme == "https", let host = LinkRules.host(url) else { return nil }
        func on(_ domain: String) -> Bool { host == domain || host.hasSuffix("." + domain) }
        if on("github.com") { return .github }
        if on("basecamp.com") { return .basecamp }
        if on("linear.app") { return .linear }
        if on("slack.com") { return .slack }
        if host == "docs.google.com" {
            // Only the three editors with a mark; Forms, Drawings and the rest
            // keep the chain. An account (/u/0/) or Workspace domain
            // (/a/example.com/) prefix comes before the editor's name.
            var parts = url.path().split(separator: "/").map { $0.lowercased() }
            if parts.count > 2, parts[0] == "u", Int(parts[1]) != nil { parts.removeFirst(2) }
            if parts.count > 2, parts[0] == "a" { parts.removeFirst(2) }
            switch parts.first {
            case "document": return .googleDocs
            case "spreadsheets": return .googleSheets
            case "presentation": return .googleSlides
            default: return nil
            }
        }
        return nil
    }

    public var title: String {
        switch self {
        case .github: "GitHub"
        case .basecamp: "Basecamp"
        case .googleDocs: "Google Docs"
        case .googleSheets: "Google Sheets"
        case .googleSlides: "Google Slides"
        case .linear: "Linear"
        case .slack: "Slack"
        }
    }

    /// The bundled template image (Simple Icons 16.35.0; Slack's taken from
    /// 15.0.0, removed in 16.0.0: user decision 2026-12-14). nil draws
    /// `symbol` instead; a missing asset draws the chain.
    public var assetName: String? {
        switch self {
        // If App Review or Slack objects: `case .slack: nil` (the SF Symbol `number`).
        case .slack: "service-slack"
        case .github: "service-github"
        case .basecamp: "service-basecamp"
        case .googleDocs: "service-googledocs"
        case .googleSheets: "service-googlesheets"
        case .googleSlides: "service-googleslides"
        case .linear: "service-linear"
        }
    }

    /// The SF Symbol drawn when there is no bundled mark (Slack's fallback,
    /// a channel's "#").
    public var symbol: String { "number" }

    /// What VoiceOver calls a link: "GitHub link", else "Link".
    public static func spokenName(_ url: URL?) -> String {
        of(url).map { "\($0.title) link" } ?? "Link"
    }

    /// A link with its label for VoiceOver: "GitHub link, github.com/…",
    /// but only "Slack link" when the label is just the service's name.
    public static func spoken(_ url: URL?, label: String) -> String {
        if let s = of(url), s.title.caseInsensitiveCompare(label) == .orderedSame { return "\(s.title) link" }
        return "\(spokenName(url)), \(label)"
    }
}
