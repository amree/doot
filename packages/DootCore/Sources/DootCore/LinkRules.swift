import Foundation

/// Link rules (PLAN 4 and 5): finding a link in pasted text, the offline
/// title for each host, the title in a fetched page, the login-page check,
/// and which title wins. Pure: the app does the pasteboard and the fetch.
public enum LinkRules {
    /// A link found in text, and what is left of the text without it.
    public struct Split: Equatable, Sendable {
        public let url: URL
        /// The rest of the text, cleaned; `nil` when no letter or digit is
        /// left (the paste was only links, or a link and a list bullet).
        public let text: String?
    }

    static let schemes: Set<String> = ["http", "https", "message", "slack"]

    /// A host on this Mac or the local network: `localhost`, a single label
    /// ("nas"), `.local` and the other private suffixes, or a literal IP
    /// address. Never fetched (review M5 should-fix 3): a GET there raises the
    /// local network permission alert and has no public title to find.
    public static func isLocalHost(_ url: URL) -> Bool {
        guard let host = url.host()?.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "[].")),
              !host.isEmpty else { return true }
        if host.contains(":") { return true }                       // IPv6
        let labels = host.split(separator: ".")
        if labels.count < 2 { return true }                         // localhost, nas
        if labels.allSatisfy({ $0.allSatisfy(\.isNumber) }) { return true } // IPv4
        // Every other form inet_aton reads as an address: 0x7f.0.0.1, 017700000001.
        var address = in_addr()
        if inet_aton(host, &address) != 0 { return true }
        let suffixes = ["localhost", "local", "lan", "internal", "home.arpa"]
        return suffixes.contains { host == $0 || host.hasSuffix(".\($0)") }
    }

    /// An address on this Mac or a private network, as resolved for a public
    /// name (4 or 16 bytes): loopback, private, link-local, carrier-grade
    /// NAT, unspecified, multicast and broadcast; IPv4-mapped IPv6 by its IPv4.
    public static func isPrivateAddress(_ a: [UInt8]) -> Bool {
        switch a.count {
        case 4:
            return a[0] == 10 || a[0] == 127 || a[0] == 0 || a[0] >= 224
                || (a[0] == 169 && a[1] == 254) || (a[0] == 172 && (16...31).contains(a[1]))
                || (a[0] == 192 && a[1] == 168) || (a[0] == 100 && a[1] & 0xC0 == 64)
        case 16:
            if a[0..<10].allSatisfy({ $0 == 0 }), a[10] == 0xFF, a[11] == 0xFF { return isPrivateAddress(Array(a[12...])) }
            if a[0..<15].allSatisfy({ $0 == 0 }), a[15] <= 1 { return true }       // :: and ::1
            return a[0] & 0xFE == 0xFC || (a[0] == 0xFE && a[1] & 0xC0 == 0x80) || a[0] == 0xFF
        default:
            return true
        }
    }

    /// Open Link opens only the schemes Doot stores (never `file:` or an app's own).
    public static func canOpen(_ url: URL) -> Bool { schemes.contains(url.scheme?.lowercased() ?? "") }

    // NSDataDetector, like NSRegularExpression, is immutable and thread-safe.
    static let detector = try! NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    /// The first link in `text` (http, https, Mail's `message:`, `slack:`)
    /// and the remaining words. Every link is removed from the words, and a
    /// Markdown link `[label](url)` leaves its label, and the punctuation
    /// wrapped around a link goes with it ("see <link>." leaves "see").
    /// Only the first 64 KB of a paste is read. `nil` with no link.
    public static func split(_ pasted: String) -> Split? {
        let text = String(pasted.prefix(64 * 1024))
        // `range` is the link itself, `tail` the end of what is removed with
        // it (the trailing punctuation `trimmed` dropped).
        var found: [(range: Range<String.Index>, tail: String.Index, url: URL)] = []
        func add(_ r: Range<String.Index>) {
            // The detector ends some matches before a long token (a JWT, a
            // signed share link), so carry on through the characters a link
            // can hold, then trim.
            let stop = text[r.upperBound...].firstIndex(where: { c in
                !(c.isASCII && (c.isLetter || c.isNumber || "-._~%/?#&=+:@!$*,;".contains(c)))
            }) ?? text.endIndex
            let t = trimmed(text, r.lowerBound..<stop)
            // Closing wrappers and punctuation after it go with it too.
            let tail = text[stop...].firstIndex(where: { !")>]}\"'”’.,;:!?*`".contains($0) }) ?? text.endIndex
            if let url = link(String(text[t])) { found.append((t, tail, url)) }
        }
        for m in detector.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            if let r = Range(m.range, in: text) { add(r) }
        }
        // Mail's "message:%3C…%3E" without slashes reads as an email address
        // to the detector, so it is found by hand.
        for m in text.matches(of: /(?i)message:%3C[^\s]+/) { add(m.range) }
        found.sort { $0.range.lowerBound < $1.range.lowerBound }
        guard let first = found.first else { return nil }

        var rest = ""
        var cursor = text.startIndex
        for f in found where f.range.lowerBound >= cursor {
            var start = f.range.lowerBound, end = f.tail, label = ""
            let before = text[cursor..<start]
            if before.hasSuffix("]("), text[f.range.upperBound...].hasPrefix(")"),
               let open = before.dropLast(2).lastIndex(of: "[") {
                label = String(text[text.index(after: open)..<text.index(start, offsetBy: -2)])
                start = open
                end = text.index(after: f.range.upperBound)
            } else {
                // Wrappers straight before the link: "<", "(", quotes, "note:".
                while start > cursor, "(<[{\"'“‘*`:".contains(text[text.index(before: start)]) {
                    start = text.index(before: start)
                }
            }
            rest += text[cursor..<start] + " " + label + " "
            cursor = end
        }
        rest += text[cursor...]
        let words = rest.contains(where: { $0.isLetter || $0.isNumber }) ? clean(rest) : nil
        return Split(url: first.url, text: words)
    }

    /// A detected link without the sentence's trailing punctuation; a
    /// closing bracket stays when it pairs with one inside the link
    /// (Wikipedia). Brackets are counted once, so this is linear.
    static func trimmed(_ text: String, _ r: Range<String.Index>) -> Range<String.Index> {
        let pairs: [Character: Character] = [")": "(", "]": "[", "}": "{", ">": "<"]
        var counts: [Character: Int] = [:]
        for c in text[r] where pairs[c] != nil || pairs.values.contains(c) { counts[c, default: 0] += 1 }
        var end = r.upperBound
        while end > r.lowerBound {
            let c = text[text.index(before: end)]
            if ".,;:!?\"'”’*`".contains(c) {
            } else if let open = pairs[c], counts[c, default: 0] > counts[open, default: 0] {
                counts[c, default: 0] -= 1
            } else {
                break
            }
            end = text.index(before: end)
        }
        return r.lowerBound..<end
    }

    /// A URL for a detected link with an allowed scheme, or `nil`. Web links
    /// need a dotted host or localhost; `message:` and `slack:` need "//",
    /// or for Mail "<" or "%3C" straight after the colon ("slack:general"
    /// is text).
    static func link(_ raw: String) -> URL? {
        guard let colon = raw.firstIndex(of: ":") else { return nil }
        let scheme = raw[..<colon].lowercased()
        let rest = raw[raw.index(after: colon)...].lowercased()
        guard schemes.contains(scheme), rest.count > 2 else { return nil }
        guard rest.hasPrefix("//")
            || (scheme == "message" && (rest.hasPrefix("<") || rest.hasPrefix("%3c")))
        else { return nil }
        let url = URL(string: raw) ?? URL(string: raw.replacingOccurrences(of: "<", with: "%3C")
            .replacingOccurrences(of: ">", with: "%3E"))
        guard let url else { return nil }
        if scheme == "http" || scheme == "https" {
            guard let host = url.host()?.lowercased(), host.contains(".") || host == "localhost" else { return nil }
        }
        return url
    }

    // MARK: Cleaning

    /// Every title Doot takes from outside (clipboard, page, URL path) goes
    /// through this: control characters become spaces, bidi embedding,
    /// override and isolate marks go (so a title cannot read backwards),
    /// whitespace collapses, and the result is cut to 300 characters.
    /// Zero-width joiners stay, for emoji and Indic scripts. `nil` if empty.
    public static func clean(_ s: String) -> String? {
        var scalars = String.UnicodeScalarView()
        for c in s.unicodeScalars.drop(while: { $0.properties.isWhitespace }).prefix(4000) {
            if (0x202A...0x202E).contains(c.value) || (0x2066...0x2069).contains(c.value) { continue }
            scalars.append(c.properties.generalCategory == .control ? " " : c)
        }
        guard let t = CaptureRules.title(String(scalars)) else { return nil }
        return t.count <= 300 ? t : CaptureRules.title(String(t.prefix(300)))
    }

    // MARK: Host rules

    /// A link's host, lowercased, with one trailing dot dropped ("github.com."
    /// is github.com); nil when it has none or starts with a dot (not a host).
    public static func host(_ url: URL) -> String? {
        guard var host = url.host()?.lowercased(), !host.isEmpty, !host.hasPrefix(".") else { return nil }
        if host.hasSuffix(".") { host.removeLast() }
        return host.isEmpty ? nil : host
    }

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
        guard var host = host(url) else { return nil }
        if host.hasPrefix("www.") { host.removeFirst(4) }
        for site in ["basecamp.com", "slack.com"] where host.hasSuffix("." + site) { return site }
        return host
    }

    /// The offline title for a link: the host's rule when one applies, else
    /// the label plus the last two path parts ("basecamp.com · todos/7392").
    /// Cleaned, so a crafted path cannot put line breaks in a title.
    public static func hostTitle(_ url: URL) -> String {
        let label = hostLabel(url) ?? url.absoluteString
        if let title = ruleTitle(url).flatMap(clean) { return title }
        let parts = url.path(percentEncoded: false).split(separator: "/").suffix(2)
        return (parts.isEmpty ? nil : clean("\(label) · \(parts.joined(separator: "/"))")) ?? clean(label) ?? label
    }

    static let basecampKinds = [
        "todos": "to-do", "todolists": "to-do list", "messages": "message", "documents": "document",
        "uploads": "file", "cards": "card", "schedule_entries": "event",
    ]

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
           !path[3].isEmpty, path[3].allSatisfy({ $0.isASCII && $0.isNumber }) {
            return "\(path[0])/\(path[1])#\(path[3])"
        }
        if host.hasSuffix(".slack.com"), ["archives", "client"].contains(path.first) {
            let workspace = host.dropLast(".slack.com".count)
            return workspace == "app" ? "Slack message" : "Slack message (\(workspace))"
        }
        if host == "mail.google.com" { return "Email" }
        if host == "basecamp.com" || host.hasSuffix(".basecamp.com") {
            // The last kind in the path, so "/todolists/1/todos/2/edit" is a to-do.
            let kind = path.last(where: { basecampKinds[$0] != nil }).flatMap { basecampKinds[$0] }
            return kind.map { "Basecamp \($0)" } ?? "Basecamp"
        }
        return nil
    }

    // MARK: Fetched pages

    /// The title of a fetched page: `og:title`, else `<title>`, entities
    /// decoded and cleaned. `nil` when neither has text, or when either one
    /// is a login or error title (a login page often has a marketing
    /// `og:title`). Linear time: it reads the first 256 KB, up to `</head>`,
    /// with plain substring searches and no regex.
    public static func pageTitle(html: String) -> String? {
        let raw = Array(html.utf8.prefix(256 * 1024))
        // memchr to each "<", then an ASCII case-insensitive compare.
        func find(_ s: StaticString, from: Int, to: Int) -> Range<Int>? {
            let n = s.utf8CodeUnitCount
            return raw.withUnsafeBufferPointer { hay -> Range<Int>? in
                guard let base = hay.baseAddress else { return nil }
                var k = from
                while k + n <= to {
                    guard let at = index(of: 0x3C, in: base, from: k, to: to) else { return nil }
                    var m = 1
                    while m < n, at + m < to, base[at + m] | 0x20 == s.utf8Start[m] { m += 1 }
                    if m == n { return at..<(at + n) }
                    k = at + 1
                }
                return nil
            }
        }
        func isTagBoundary(_ k: Int) -> Bool {
            guard k < raw.count else { return false }
            switch raw[k] {
            case 0x20, 0x09, 0x0A, 0x0D, 0x0C, 0x2F, 0x3E: return true
            default: return false
            }
        }
        let end = find("</head", from: 0, to: raw.count)?.lowerBound ?? raw.count

        var og: String?
        var i = 0
        while og == nil, let m = find("<meta", from: i, to: end) {
            i = m.upperBound
            guard isTagBoundary(i) else { continue }
            guard let close = tagEnd(raw, from: i, to: end) else { break }
            let attrs = close > i + 1 ? attributes(raw[i..<close]) : [:]
            if (attrs["property"] ?? attrs["name"])?.lowercased() == "og:title" { og = attrs["content"] ?? "" }
            i = close
        }

        var title: String?
        var j = 0
        while title == nil, let t = find("<title", from: j, to: end) {
            j = t.upperBound
            guard isTagBoundary(j) else { continue }
            guard let open = tagEnd(raw, from: j, to: end),
                  let close = find("</title", from: open + 1, to: end) else { break }
            title = String(decoding: raw[(open + 1)..<close.lowerBound], as: UTF8.self)
        }

        let candidates = [og, title].compactMap { $0.flatMap { clean(decodeEntities(String($0.prefix(2000)))) } }
        if candidates.contains(where: isLoginTitle) { return nil }
        return candidates.first
    }

    static func index(of byte: UInt8, in base: UnsafePointer<UInt8>, from: Int, to: Int) -> Int? {
        guard from < to, let hit = memchr(base + from, Int32(byte), to - from) else { return nil }
        return base.distance(to: hit.assumingMemoryBound(to: UInt8.self))
    }

    /// The `>` that ends a tag, skipping any inside quoted values.
    static func tagEnd(_ b: [UInt8], from: Int, to: Int) -> Int? {
        b.withUnsafeBufferPointer { buf -> Int? in
            guard let base = buf.baseAddress else { return nil }
            var k = from
            while let gt = index(of: 0x3E, in: base, from: k, to: to) {
                let dq = index(of: 0x22, in: base, from: k, to: gt)
                let sq = index(of: 0x27, in: base, from: k, to: dq ?? gt)
                guard let q = sq ?? dq else { return gt }
                guard let close = index(of: base[q], in: base, from: q + 1, to: to) else { return nil }
                k = close + 1
            }
            return nil
        }
    }

    /// A tag's attributes, names lowercased, values quoted or bare. First wins.
    static func attributes(_ s: ArraySlice<UInt8>) -> [String: String] {
        func isSpace(_ c: UInt8) -> Bool { c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D || c == 0x0C }
        var out: [String: String] = [:]
        var k = s.startIndex
        while k < s.endIndex {
            while k < s.endIndex, isSpace(s[k]) || s[k] == 0x2F { k += 1 }
            let nameStart = k
            while k < s.endIndex, !isSpace(s[k]), s[k] != 0x3D, s[k] != 0x2F { k += 1 }
            let name = String(decoding: s[nameStart..<k], as: UTF8.self).lowercased()
            while k < s.endIndex, isSpace(s[k]) { k += 1 }
            guard k < s.endIndex, s[k] == 0x3D else { continue }
            k += 1
            while k < s.endIndex, isSpace(s[k]) { k += 1 }
            let value: ArraySlice<UInt8>
            if k < s.endIndex, s[k] == 0x22 || s[k] == 0x27 {
                let q = s[k]
                k += 1
                let start = k
                while k < s.endIndex, s[k] != q { k += 1 }
                value = s[start..<k]
                if k < s.endIndex { k += 1 }
            } else {
                let start = k
                while k < s.endIndex, !isSpace(s[k]) { k += 1 }
                value = s[start..<k]
            }
            if !name.isEmpty, out[name] == nil { out[name] = String(decoding: value, as: UTF8.self) }
        }
        return out
    }

    /// The Latin-1 entities, U+00A0 to U+00FF in order (HTML 4).
    static let latin1 = """
        nbsp iexcl cent pound curren yen brvbar sect uml copy ordf laquo not shy reg macr deg plusmn \
        sup2 sup3 acute micro para middot cedil sup1 ordm raquo frac14 frac12 frac34 iquest Agrave \
        Aacute Acirc Atilde Auml Aring AElig Ccedil Egrave Eacute Ecirc Euml Igrave Iacute Icirc Iuml \
        ETH Ntilde Ograve Oacute Ocirc Otilde Ouml times Oslash Ugrave Uacute Ucirc Uuml Yacute THORN \
        szlig agrave aacute acirc atilde auml aring aelig ccedil egrave eacute ecirc euml igrave iacute \
        icirc iuml eth ntilde ograve oacute ocirc otilde ouml divide oslash ugrave uacute ucirc uuml \
        yacute thorn yuml
        """.split(separator: " ").map(String.init)

    static let entities: [String: String] = Dictionary(uniqueKeysWithValues: latin1.enumerated().map {
        ($1, String(Character(Unicode.Scalar(UInt8(0xA0 + $0)))))
    }).merging([
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": " ",
        "ndash": "–", "mdash": "—", "middot": "·", "hellip": "…", "bull": "•",
        "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”", "laquo": "«", "raquo": "»",
        "trade": "™", "euro": "€", "dagger": "†", "permil": "‰", "larr": "←", "rarr": "→",
        "oelig": "œ", "OElig": "Œ", "scaron": "š", "Scaron": "Š", "zwj": "\u{200D}", "zwnj": "\u{200C}",
    ]) { a, _ in a }

    // ponytail: Latin-1 plus common punctuation, not all 2,000 HTML5 names;
    // add the rest when a real page needs them. The app decodes the body by
    // the response's charset and passes `fetched: nil` when that fails.
    /// Named and numeric entities, in one pass so "&amp;lt;" stays "&lt;".
    static func decodeEntities(_ s: String) -> String {
        s.replacing(/&(#[xX]?[0-9a-fA-F]{1,8}|[a-zA-Z][a-zA-Z0-9]{1,9});/) { m in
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
        "log in", "login", "log on", "sign in", "signin", "sign-in", "sign on", "sign up",
        "single sign-on", "sso", "please sign in", "log in or sign up", "authentication required",
        "page not found", "not found", "404", "403 forbidden", "forbidden", "access denied",
        "just a moment...", "attention required!",
    ]
    static let productNames: Set<String> = [
        "slack", "linear", "basecamp", "github", "google", "gmail", "notion", "jira", "figma", "atlassian",
    ]

    /// A title that names a login wall, an error or challenge page, or only
    /// the product: "Log in", "Sign in · Slack", "Basecamp: Sign in", "Log
    /// in to Linear", "Just a moment...", "Linear", "Notion – The all-in-one
    /// workspace". A login segment counts only in a short title (at most
    /// three segments, the others at most two words each), so "Sign in
    /// button broken · Issue #42" and "Login - redesign the form" pass.
    public static func isLoginTitle(_ title: String) -> Bool {
        guard let t = clean(title)?.lowercased() else { return true }
        if productNames.contains(t) || loginWords.contains(t) { return true }
        let segments = t.split(separator: /\s*[·|:–—•]\s*|\s+-\s+/)
            .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard segments.count <= 3 else { return false }
        // "Notion | Where teams work": the product, then a tagline.
        if segments.count == 2, productNames.contains(segments[0]) { return true }
        func words(_ s: String) -> Int { s.split(separator: " ").count }
        func isLogin(_ seg: String) -> Bool {
            if loginWords.contains(seg) { return true }
            for p in ["log in to ", "sign in to ", "login to "] where seg.hasPrefix(p) {
                return words(String(seg.dropFirst(p.count))) <= 3
            }
            if seg.hasPrefix("sign in with ") { return words(String(seg.dropFirst(13))) == 1 }
            return false
        }
        return segments.indices.contains { i in
            isLogin(segments[i]) && segments.indices.allSatisfy { $0 == i || words(segments[$0]) <= 2 }
        }
    }

    /// A path segment that is a login page wherever it appears, once its
    /// extension and separators are gone ("wp-login.php", "Log-In", "sign_in").
    static let loginSegments: Set<String> = ["login", "signin", "logon", "signon", "wplogin", "servicelogin"]
    /// Words that mean a login only as the first segment ("/sso/start",
    /// "/oauth/authorize"); "/docs/auth" is an article.
    static let loginRoots: Set<String> = ["sso", "auth", "oauth", "oauth2", "saml", "saml2", "authorize"]

    /// The plan's redirect rule: the fetch ended on a login page. Either a
    /// path segment the requested path lacked is a login segment ("/wp-login.php",
    /// "/account/log-in", "/Login.aspx"; not "/blog/how-to-login"), or the
    /// first segment is a login root ("/sso/start"; not "/docs/auth"), or it
    /// moved to a login host ("login.", "auth.", "accounts.", "sso.").
    /// Slack's "/?redir=…" has no path and is caught by its title "Slack".
    public static func isLoginRedirect(requested: URL, final: URL?) -> Bool {
        guard let final else { return false }
        if let host = final.host()?.lowercased(), host != requested.host()?.lowercased(),
           ["login.", "auth.", "accounts.", "sso."].contains(where: { host.hasPrefix($0) }) {
            return true
        }
        func segments(_ u: URL) -> [String] {
            u.path().lowercased().split(separator: "/").map { seg in
                let stem = seg.split(separator: ".").first ?? seg
                return String(stem.filter { $0.isLetter || $0.isNumber })
            }
        }
        let asked = Set(segments(requested))
        let path = segments(final)
        if let root = path.first, loginRoots.contains(root), !asked.contains(root) { return true }
        return path.contains { loginSegments.contains($0) && !asked.contains($0) }
    }

    // MARK: Decision

    /// The task title for a pasted link, in PLAN 5's order: the title the
    /// clipboard carried (used as it is, cleaned; no login check, since the
    /// browser was logged in), then a fetched title, then the host rule or
    /// its fallback. A fetched title is used only when the HTTP status is
    /// 2xx (`status` nil means unknown, taken as fine), the fetch did not end
    /// on a login page, and the title is not a login title. Call with
    /// `fetched: nil` for the provisional title, and again when the fetch
    /// returns. Typed text from a mixed paste (`Split.text`) is the title
    /// outright and skips this.
    public static func title(
        clipboard: String?, url: URL, fetched: String? = nil, finalURL: URL? = nil, status: Int? = nil
    ) -> String {
        if let c = clipboardTitle(clipboard) { return c }
        return acceptedFetch(fetched, url: url, finalURL: finalURL, status: status) ?? hostTitle(url)
    }

    /// A fetched title, cleaned, if the fetch counts: 2xx (nil status taken
    /// as fine), not a login page, not a login title. Shared by the paste
    /// rule above and the link popover's offer.
    static func acceptedFetch(_ fetched: String?, url: URL, finalURL: URL?, status: Int?) -> String? {
        guard let f = fetched.flatMap(clean), (200..<300).contains(status ?? 200), !isLoginTitle(f),
              !isLoginRedirect(requested: url, final: finalURL) else { return nil }
        return f
    }

    /// A title the clipboard carried, cleaned; nil when blank or only a
    /// link (often the URL again).
    public static func clipboardTitle(_ clipboard: String?) -> String? {
        guard let c = clipboard.flatMap(clean), split(c).map({ $0.text != nil }) ?? true else { return nil }
        return c
    }

    /// The page title a browser put on the pasteboard beside the link:
    /// `public.url-name` (Safari, Chrome), else the first title of
    /// `WebURLsWithTitlesPboardType` (an array of URLs, then of titles).
    public static func pasteboardTitle(urlName: String?, urlsWithTitles: [[String]]?) -> String? {
        clipboardTitle(urlName) ?? clipboardTitle((urlsWithTitles?.count ?? 0) > 1 ? urlsWithTitles?[1].first : nil)
    }
}
