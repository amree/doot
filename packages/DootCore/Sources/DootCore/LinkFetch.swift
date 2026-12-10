import Foundation

/// The link title fetch (PLAN 5; DECISIONS, M5): a plain URLSession GET of
/// the page's HTML only. Ephemeral, no cookies, no cache, about 5 seconds,
/// the body read up to `</head>` or 512 KB, redirects followed only to http
/// and https. Nothing else is loaded: no icons, no images, no other host.
public struct LinkFetch: Equatable, Sendable {
    /// The body as text, decoded by the response's charset (UTF-8 when it
    /// names none); nil when it could not be decoded.
    public var html: String?
    /// Where the fetch ended after redirects.
    public var finalURL: URL?
    /// The HTTP status, for `LinkRules.title`.
    public var status: Int?
    /// Bytes of the body read before reading stopped: the head's end or the
    /// cap, whichever came first (tests check the fetch stops).
    public var bytesRead = 0

    public init(html: String?, finalURL: URL?, status: Int?) {
        (self.html, self.finalURL, self.status) = (html, finalURL, status)
    }

    /// The setting is on and the link is a public web page: no fetch for
    /// Mail's `message:` or `slack:` links, none on this Mac or the local
    /// network (`LinkRules.isLocalHost`), and none at all with the setting off.
    public static func shouldFetch(_ url: URL, enabled: Bool) -> Bool {
        enabled && ["http", "https"].contains(url.scheme?.lowercased() ?? "") && !LinkRules.isLocalHost(url)
    }

    /// Safari's frozen User-Agent: no app name and no macOS build (review M5
    /// should-fix 4), so the site learns no more than from any Mac browser.
    public static let userAgent =
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"

    /// A redirect is followed only to http or https, and never to this Mac
    /// or the local network (a public page could otherwise send the fetch there).
    public static func allowsRedirect(to url: URL?) -> Bool {
        guard let url, ["http", "https"].contains(url.scheme?.lowercased() ?? "") else { return false }
        return !LinkRules.isLocalHost(url)
    }

    public static let maxBytes = 512 * 1024
    public static let timeout: TimeInterval = 5

    /// Whether `data` holds the end of the head, in any case: reading can
    /// stop there. `from`: where the new bytes start (the 6 before it are
    /// searched again, so a tag cut between two chunks is found).
    public static func hasHeadEnd(_ data: Data, from: Int = 0) -> Bool {
        let tag = Array("</head>".utf8)
        let bytes = [UInt8](data[(data.startIndex + max(0, from - tag.count + 1))...])
        guard bytes.count >= tag.count else { return false }
        for i in 0...(bytes.count - tag.count) where bytes[i] == 0x3C {
            if (1..<tag.count).allSatisfy({ bytes[i + $0] | 0x20 == tag[$0] | 0x20 }) { return true }
        }
        return false
    }

    /// The body as text by the response's charset; UTF-8 when there is none.
    /// A body cut at the byte cap may end mid-character: the last few bytes
    /// are dropped until it decodes.
    public static func decode(_ data: Data, charset: String?) -> String? {
        var encoding = String.Encoding.utf8
        if let charset {
            let cf = CFStringConvertIANACharSetNameToEncoding(charset as CFString)
            guard cf != kCFStringEncodingInvalidId else { return nil }
            encoding = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(cf))
        }
        for cut in 0...min(3, data.count) {
            if let s = String(data: data.dropLast(cut), encoding: encoding) { return s }
        }
        return nil
    }

    /// The session's configuration: ephemeral, no cookies, no cache, the
    /// timeout. `protocolClasses` lets tests and drive serve fixtures.
    public static func configuration(protocolClasses: [AnyClass] = []) -> URLSessionConfiguration {
        let c = URLSessionConfiguration.ephemeral
        c.httpCookieStorage = nil
        c.httpShouldSetCookies = false
        c.httpCookieAcceptPolicy = .never
        c.urlCache = nil
        c.requestCachePolicy = .reloadIgnoringLocalCacheData
        c.timeoutIntervalForRequest = timeout
        c.timeoutIntervalForResource = timeout
        if !protocolClasses.isEmpty { c.protocolClasses = protocolClasses + (c.protocolClasses ?? []) }
        return c
    }
}

/// What fetches a link's page. The app uses `SessionLinkFetcher`; tests a fake.
public protocol LinkFetching: Sendable {
    func fetch(_ url: URL) async -> LinkFetch?
}

/// The real fetch, on its own ephemeral session.
public final class SessionLinkFetcher: NSObject, LinkFetching, URLSessionTaskDelegate {
    private let session: URLSession

    public init(configuration: URLSessionConfiguration = LinkFetch.configuration()) {
        session = URLSession(configuration: configuration)
    }

    /// nil when the request failed (offline, timeout, refused redirect to
    /// another scheme ends on the 3xx response instead).
    public func fetch(_ url: URL) async -> LinkFetch? {
        guard LinkFetch.allowsRedirect(to: url) else { return nil }
        var request = URLRequest(url: url)
        request.setValue("text/html", forHTTPHeaderField: "Accept")
        request.setValue(LinkFetch.userAgent, forHTTPHeaderField: "User-Agent")
        do {
            let (bytes, response) = try await session.bytes(for: request, delegate: self)
            let http = response as? HTTPURLResponse
            // Not a page (a download, an image): nothing to read.
            if let type = response.mimeType, !type.contains("html") {
                bytes.task.cancel()
                return LinkFetch(html: nil, finalURL: response.url, status: http?.statusCode)
            }
            var data = Data()
            var chunk = Data()
            for try await byte in bytes {
                chunk.append(byte)
                if chunk.count < 4096 { continue }
                let from = data.count
                data.append(chunk)
                chunk.removeAll(keepingCapacity: true)
                if data.count >= LinkFetch.maxBytes || LinkFetch.hasHeadEnd(data, from: from) { break }
            }
            data.append(chunk)
            bytes.task.cancel()
            var result = LinkFetch(html: LinkFetch.decode(data.prefix(LinkFetch.maxBytes), charset: response.textEncodingName),
                                   finalURL: response.url, status: http?.statusCode)
            result.bytesRead = data.count
            return result
        } catch {
            return nil
        }
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                           newRequest request: URLRequest) async -> URLRequest? {
        LinkFetch.allowsRedirect(to: request.url) ? request : nil
    }
}
