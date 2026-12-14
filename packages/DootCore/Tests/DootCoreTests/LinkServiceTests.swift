import Foundation
import Testing
@testable import DootCore

@Suite struct LinkServiceTests {
    func s(_ link: String) -> LinkService? { LinkService.of(URL(string: link)) }

    @Test func eachService() {
        #expect(s("https://github.com/acme/api/issues/42") == .github)
        #expect(s("https://gist.github.com/someone/abc") == .github)
        #expect(s("https://basecamp.com/123/projects") == .basecamp)
        #expect(s("https://3.basecamp.com/123/buckets/456/todos/789") == .basecamp)
        #expect(s("https://docs.google.com/document/d/abc/edit") == .googleDocs)
        #expect(s("https://docs.google.com/spreadsheets/d/abc/edit") == .googleSheets)
        #expect(s("https://docs.google.com/presentation/d/abc/edit") == .googleSlides)
        #expect(s("https://linear.app/acme/issue/ENG-482") == .linear)
        #expect(s("https://acme.slack.com/archives/C024BE91L/p1765350000") == .slack)
        #expect(s("https://app.slack.com/client/T1/C1") == .slack)
        #expect(s("https://slack.com/intl/en") == .slack)
        #expect(s("slack://channel?team=T1&id=C1") == .slack)
    }

    @Test func noneForTheRestAndLookalikes() {
        #expect(s("https://evilgithub.com/x") == nil)
        #expect(s("https://github.com.evil.example/x") == nil)
        #expect(s("https://notlinear.app/x") == nil)
        #expect(s("https://slack.com.example.net") == nil)
        #expect(s("https://docs.google.com/forms/d/abc") == nil)
        #expect(s("https://drive.google.com/file/d/abc") == nil)
        #expect(s("https://example.com") == nil)
        #expect(s("message://%3Cabc@mail.example.com%3E") == nil)
        #expect(s("ftp://github.com/x") == nil)
        #expect(LinkService.of(nil) == nil)
    }

    @Test func hostsIgnoreCaseAndATrailingDot() {
        #expect(s("https://GitHub.COM/acme") == .github)
        #expect(s("HTTPS://Docs.Google.com/document/d/1") == .googleDocs)
        #expect(s("https://linear.app./acme") == .linear)
    }

    @Test func namesAndAssets() {
        #expect(LinkService.spokenName(URL(string: "https://github.com/a")) == "GitHub link")
        #expect(LinkService.spokenName(URL(string: "https://example.com")) == "Link")
        #expect(LinkService.allCases.allSatisfy { $0.assetName == "service-\($0.rawValue.lowercased())" })
        #expect(LinkService.slack.symbol == "number")
    }
}
