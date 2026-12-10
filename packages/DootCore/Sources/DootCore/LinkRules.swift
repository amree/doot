import Foundation

/// Link rules (PLAN 4 and 5): finding a link in pasted text, the offline
/// title for each host, the title in a fetched page, the login-page check,
/// and which title wins. Pure: the app does the pasteboard and the fetch.
public enum LinkRules {
    /// A link found in text, and what is left of the text without it.
    public struct Split: Equatable, Sendable {
        public let url: URL
        /// The rest of the text, whitespace collapsed; `nil` when the paste
        /// was only the link.
        public let text: String?
    }

    static let schemes: Set<String> = ["http", "https", "message", "slack"]

    /// The first link in `text` (http, https, Mail's `message:`, `slack:`),
    /// with wrapping quotes, brackets and trailing punctuation removed, and
    /// the remaining words. `nil` when there is no link.
    public static func split(_ text: String) -> Split? {
        let tokens = text.split(whereSeparator: { $0.isWhitespace || $0.isNewline })
        for (i, token) in tokens.enumerated() {
            guard let url = link(in: String(token)) else { continue }
            var rest = tokens
            rest.remove(at: i)
            return Split(url: url, text: CaptureRules.title(rest.joined(separator: " ")))
        }
        return nil
    }

    static func link(in token: String) -> URL? {
        var s = Substring(token)
        while let c = s.first, "(<[{\"'“‘".contains(c) { s = s.dropFirst() }
        guard let colon = s.firstIndex(of: ":"),
              schemes.contains(s[..<colon].lowercased())
        else { return nil }
        // "slack:general" is text; a link has "//", or Mail's "message:<id>".
        let rest = s[s.index(after: colon)...].lowercased()
        guard rest.count > 2, rest.hasPrefix("//")
            || (s[..<colon].lowercased() == "message" && (rest.hasPrefix("<") || rest.hasPrefix("%3c")))
        else { return nil }
        // Trailing punctuation belongs to the sentence, except a closing
        // bracket that pairs with one inside the link (Wikipedia URLs).
        while let c = s.last {
            if ".,;:!?\"'”’".contains(c) { s = s.dropLast(); continue }
            if let open = ["]": "[", ")": "(", "}": "{", ">": "<"][c],
               s.filter({ $0 == c }).count > s.filter({ String($0) == open }).count {
                s = s.dropLast(); continue
            }
            break
        }
        let raw = String(s)
        let url = URL(string: raw) ?? URL(string: raw.replacingOccurrences(of: "<", with: "%3C")
            .replacingOccurrences(of: ">", with: "%3E"))
        guard let url else { return nil }
        let scheme = url.scheme?.lowercased()
        if scheme == "http" || scheme == "https" {
            guard let host = url.host(), host.contains(".") else { return nil }
        }
        return url
    }

    // MARK: Host rules

    /// The grey label beside a linked task: "Mail" for a Mail message,
    /// "Slack" for a `slack:` link, otherwise the host without "www.", with
    /// workspace subdomains of Basecamp and Slack dropped ("3.basecamp.com"
    /// shows "basecamp.com", as the canvas does).
    public static func hostLabel(_ url: URL) -> String? {
        switch url.scheme?.lowercased() {
        case "message": return "Mail"
        case "slack": return "Slack"
        default: break
        }
        guard var host = url.host()?.lowercased(), !host.isEmpty else { return nil }
        if host.hasPrefix("www.") { host.removeFirst(4) }
        for site in ["basecamp.com", "slack.com"] where host.hasSuffix("." + site) { return site }
        return host
    }

    /// The offline title for a link: the host's rule when one applies, else
    /// the label plus the last two path parts ("basecamp.com · todos/7392").
    public static func hostTitle(_ url: URL) -> String {
        if let title = ruleTitle(url) { return title }
        let label = hostLabel(url) ?? url.absoluteString
        let parts = url.path(percentEncoded: false).split(separator: "/").suffix(2)
        return parts.isEmpty ? label : "\(label) · \(parts.joined(separator: "/"))"
    }

    static func ruleTitle(_ url: URL) -> String? {
        switch url.scheme?.lowercased() {
        case "message": return "Email"
        case "slack": return "Slack message"
        default: break
        }
        guard var host = url.host()?.lowercased() else { return nil }
        if host.hasPrefix("www.") { host.removeFirst(4) }
        let path = url.path().split(separator: "/").map { $0.removingPercentEncoding ?? String($0) }

        if host == "linear.app", path.count >= 3, path[1] == "issue" {
            let id = path[2].uppercased()
            guard path.count >= 4 else { return id }
            let words = path[3].split(separator: "-").joined(separator: " ")
            return words.isEmpty ? id : "\(id) \(words.prefix(1).uppercased())\(words.dropFirst())"
        }
        if host == "github.com", path.count >= 4, ["issues", "pull"].contains(path[2]),
           Int(path[3]) != nil {
            return "\(path[0])/\(path[1])#\(path[3])"
        }
        if host.hasSuffix(".slack.com"), ["archives", "client"].contains(path.first) {
            let workspace = host.dropLast(".slack.com".count)
            return workspace == "app" ? "Slack message" : "Slack message (\(workspace))"
        }
        if host == "basecamp.com" || host.hasSuffix(".basecamp.com") {
            let kinds = ["todos": "to-do", "todolists": "to-do list", "messages": "message",
                         "documents": "document", "uploads": "file", "cards": "card",
                         "schedule_entries": "event"]
            // The kind is the last word part of the path, before the id.
            let kind = path.last(where: { Int($0) == nil }).flatMap { kinds[$0] }
            return kind.map { "Basecamp \($0)" } ?? "Basecamp"
        }
        return nil
    }

    // MARK: Fetched pages

    /// The title of a fetched page: `og:title`, else `<title>`, with
    /// entities decoded and whitespace collapsed. `nil` when neither has text.
    public static func pageTitle(html: String) -> String? {
        for tag in html.matches(of: /(?i)<meta\b[^>]*>/) {
            let attrs = attributes(String(tag.output))
            if (attrs["property"] ?? attrs["name"])?.lowercased() == "og:title",
               let title = attrs["content"].flatMap({ CaptureRules.title(decodeEntities($0)) }) {
                return title
            }
        }
        if let m = html.firstMatch(of: /(?is)<title\b[^>]*>(.*?)<\/title>/) {
            return CaptureRules.title(decodeEntities(String(m.output.1)))
        }
        return nil
    }

    static func attributes(_ tag: String) -> [String: String] {
        var out: [String: String] = [:]
        for m in tag.matches(of: /([\w:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/) {
            out[m.output.1.lowercased()] = String(m.output.2 ?? m.output.3 ?? "")
        }
        return out
    }

    static let entities: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": " ",
        "ndash": "–", "mdash": "—", "middot": "·", "hellip": "…", "bull": "•",
        "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”", "laquo": "«", "raquo": "»",
        "copy": "©", "reg": "®", "trade": "™",
    ]

    // ponytail: common named entities only ("&eacute;" stays raw); pages
    // usually send UTF-8 text, LPMetadataProvider decodes the rest.
    /// Named and numeric entities, in one pass so "&amp;lt;" stays "&lt;".
    static func decodeEntities(_ s: String) -> String {
        s.replacing(/&(#[xX]?[0-9a-fA-F]+|[a-zA-Z]+);/) { m in
            let name = String(m.output.1)
            if name.hasPrefix("#") {
                let hex = name.dropFirst().first.map { $0 == "x" || $0 == "X" } ?? false
                let digits = name.dropFirst(hex ? 2 : 1)
                if let code = UInt32(digits, radix: hex ? 16 : 10), let scalar = Unicode.Scalar(code) {
                    return String(Character(scalar))
                }
            } else if let value = entities[name] {
                return value
            }
            return String(m.output.0)
        }
    }

    // MARK: Login pages

    static let loginWords: Set<String> = [
        "log in", "login", "log on", "sign in", "signin", "sign on", "sign up", "single sign-on",
        "sso", "authentication required", "page not found", "not found", "404", "access denied",
    ]
    static let productNames: Set<String> = [
        "slack", "linear", "basecamp", "github", "google", "notion", "jira", "figma", "atlassian",
    ]

    /// A title that names a login wall, an error page or only the product:
    /// "Log in", "Sign in · Slack", "Basecamp: Sign in", "Log in to Linear",
    /// "Linear". A segment must be the login phrase on its own, so
    /// "Sign in button broken · Issue #42" passes.
    public static func isLoginTitle(_ title: String) -> Bool {
        let t = (CaptureRules.title(title) ?? "").lowercased()
        if t.isEmpty || productNames.contains(t) || loginWords.contains(t) { return true }
        let segments = t.split(separator: /\s*[·|:–—•]\s*|\s+-\s+/).map { $0.trimmingCharacters(in: .whitespaces) }
        return segments.contains { seg in
            loginWords.contains(seg)
                || ["log in to ", "sign in to ", "login to ", "sign in with "].contains { seg.hasPrefix($0) }
        }
    }

    /// The plan's redirect rule: the fetch ended somewhere else, on a path
    /// with a login segment ("/login", "/sso/start", "/oauth/authorize")
    /// that the requested path did not have. Whole segments, so "/authors"
    /// and "/espresso" pass, and so does a link that only lost its fragment.
    public static func isLoginRedirect(requested: URL, final: URL?) -> Bool {
        guard let final, final != requested else { return false }
        func segments(_ u: URL) -> Set<String> { Set(u.path().lowercased().split(separator: "/").map(String.init)) }
        let login: Set = ["login", "signin", "sign_in", "sign-in", "sso", "auth", "oauth", "saml", "authorize"]
        return !segments(final).subtracting(segments(requested)).isDisjoint(with: login)
    }

    // MARK: Decision

    /// The task title for a pasted link, in PLAN 5's order: the title the
    /// clipboard carried, then a fetched title that is not a login page,
    /// then the host rule or its fallback. Call with `fetched: nil` for the
    /// provisional title, and again when the fetch returns. Typed text from
    /// a mixed paste (`Split.text`) is the title outright and skips this.
    public static func title(clipboard: String?, url: URL, fetched: String? = nil, finalURL: URL? = nil) -> String {
        // A clipboard "title" that is only a link (often the URL again) is none.
        if let c = clipboard.flatMap(CaptureRules.title), split(c).map({ $0.text != nil }) ?? true,
           !isLoginTitle(c) {
            return c
        }
        if let f = fetched.flatMap(CaptureRules.title), !isLoginTitle(f),
           !isLoginRedirect(requested: url, final: finalURL) {
            return f
        }
        return hostTitle(url)
    }
}
