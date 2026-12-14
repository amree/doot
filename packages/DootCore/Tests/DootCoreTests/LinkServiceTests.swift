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

    /// Review: the Google editors behind an account or Workspace prefix, in any case.
    @Test func googlePrefixesAndCase() {
        #expect(s("https://docs.google.com/u/0/document/d/1/edit") == .googleDocs)
        #expect(s("https://docs.google.com/a/example.com/spreadsheets/d/1") == .googleSheets)
        #expect(s("https://docs.google.com/Document/d/1") == .googleDocs)
        #expect(s("https://docs.google.com/forms/d/1/document") == nil)
        #expect(s("https://x.docs.google.com/document/d/1") == nil)
        #expect(s("https://docs.google.com/u/x/document/d/1") == nil)
    }

    @Test func schemesPortsAndUserInfo() {
        #expect(s("http://github.com/acme") == .github)
        #expect(s("slack-evil://x") == nil)
        #expect(s("https://github.com:443/acme") == .github)
        #expect(s("https://github.com@evil.example/x") == nil)
        #expect(s("https://evil.example@github.com/x") == .github)
        #expect(s("https://www.github.com/acme") == .github)
        #expect(s("https://files.slack.com/x") == .slack)
        #expect(s("https://foo.linear.app/x") == .linear)
    }

    @Test func idnLookalikesAreNobodys() {
        #expect(s("https://gıthub.com/acme") == nil)       // dotless ı
        #expect(s("https://xn--gthub-n4a.com/acme") == nil)
        #expect(s("https://githuḃ.com/acme") == nil)
    }

    @Test func onlyOneTrailingDot() {
        #expect(s("https://github.com./a") == .github)
        #expect(s("https://.github.com/a") == nil)
        #expect(LinkRules.hostLabel(URL(string: "https://example.com./a")!) == "example.com")
    }

    @Test func everyServicesSpokenName() {
        let names = LinkService.allCases.map(\.title)
        #expect(names == ["GitHub", "Basecamp", "Google Docs", "Google Sheets", "Google Slides", "Linear", "Slack"])
        #expect(LinkService.spoken(URL(string: "slack://channel?id=C1"), label: "Slack") == "Slack link")
        #expect(LinkService.spoken(URL(string: "https://github.com/a/b"), label: "github.com/a/b") == "GitHub link, github.com/a/b")
        #expect(LinkService.spoken(URL(string: "https://example.com"), label: "example.com") == "Link, example.com")
    }
}
