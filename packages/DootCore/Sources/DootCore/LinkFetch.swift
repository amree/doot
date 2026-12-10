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

    public init(html: String?, finalURL: URL?, status: Int?) {
        (self.html, self.finalURL, self.status) = (html, finalURL, status)
    }

    /// The setting is on and the link is a web page: no fetch for Mail's
    /// `message:` or `slack:` links, and none at all with the setting off.
    public static func shouldFetch(_ url: URL, enabled: Bool) -> Bool {
        enabled && ["http", "https"].contains(url.scheme?.lowercased() ?? "")
    }

    /// A redirect is followed only to http or https.
    public static func allowsRedirect(to url: URL?) -> Bool {
        ["http", "https"].contains(url?.scheme?.lowercased() ?? "")
    }

    public static let maxBytes = 512 * 1024
    public static let timeout: TimeInterval = 5

    /// Whether `data` holds the end of the head: reading can stop there.
    public static func hasHeadEnd(_ data: Data) -> Bool {
        data.range(of: Data("</head>".utf8)) != nil || data.range(of: Data("</HEAD>".utf8)) != nil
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
        do {
            let (bytes, response) = try await session.bytes(for: request, delegate: self)
            var data = Data()
            var chunk = Data()
            for try await byte in bytes {
                chunk.append(byte)
                if chunk.count < 4096 { continue }
                data.append(chunk)
                chunk.removeAll(keepingCapacity: true)
                if data.count >= LinkFetch.maxBytes || LinkFetch.hasHeadEnd(data) { break }
            }
            data.append(chunk)
            bytes.task.cancel()
            let http = response as? HTTPURLResponse
            return LinkFetch(html: LinkFetch.decode(data.prefix(LinkFetch.maxBytes), charset: response.textEncodingName),
                             finalURL: response.url, status: http?.statusCode)
        } catch {
            return nil
        }
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                           newRequest request: URLRequest) async -> URLRequest? {
        LinkFetch.allowsRedirect(to: request.url) ? request : nil
    }
}
