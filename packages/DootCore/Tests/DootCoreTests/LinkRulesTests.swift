import Foundation
import Testing
import DootCore

private func u(_ s: String) -> URL { URL(string: s)! }

@Suite struct LinkSplitTests {
    @Test func mixedPasteSplitsLinkFromTitle() {
        let s = LinkRules.split("fix this https://linear.app/acme/issue/ENG-482/fix-webhook-retry please")
        #expect(s?.url == u("https://linear.app/acme/issue/ENG-482/fix-webhook-retry"))
        #expect(s?.text == "fix this please")
    }

    @Test func linkOnlyHasNoText() {
        let s = LinkRules.split("  https://github.com/acme/web/pull/42\n")
        #expect(s?.url == u("https://github.com/acme/web/pull/42"))
        #expect(s?.text == nil)
    }

    @Test func noLink() {
        #expect(LinkRules.split("Buy milk") == nil)
        #expect(LinkRules.split("") == nil)
        #expect(LinkRules.split("ratio 3:4 at noon") == nil)
        #expect(LinkRules.split("call mom: tomorrow") == nil)
        #expect(LinkRules.split("check https://") == nil)
        #expect(LinkRules.split("post in slack:general") == nil)
        #expect(LinkRules.split("message:me later") == nil)
    }

    @Test func trailingPunctuationIsDropped() {
        #expect(LinkRules.split("see https://3.basecamp.com/123/buckets/456/todos/789.")?.url
            == u("https://3.basecamp.com/123/buckets/456/todos/789"))
        #expect(LinkRules.split("(https://github.com/acme/web/issues/7), then ship")?.url
            == u("https://github.com/acme/web/issues/7"))
        #expect(LinkRules.split("\"https://linear.app/acme/issue/ENG-1/x\"!")?.url
            == u("https://linear.app/acme/issue/ENG-1/x"))
        #expect(LinkRules.split("read <https://example.com/a?b=1>")?.url == u("https://example.com/a?b=1"))
    }

    @Test func balancedBracketInsideLinkIsKept() {
        #expect(LinkRules.split("read https://en.wikipedia.org/wiki/Getting_Things_Done_(book).")?.url
            == u("https://en.wikipedia.org/wiki/Getting_Things_Done_(book)"))
    }

    @Test func mailLinksKeepTheirExactText() {
        let mail = "message://%3C1A2B3C@mail.gmail.com%3E"
        let s = LinkRules.split("reply to landlord \(mail)")
        #expect(s?.url.absoluteString == mail)
        #expect(s?.text == "reply to landlord")
        #expect(LinkRules.split("message:%3Cabc@example.com%3E")?.url.absoluteString == "message:%3Cabc@example.com%3E")
        #expect(LinkRules.split("message://<abc@example.com>")?.url.absoluteString == "message://%3Cabc@example.com%3E")
    }

    @Test func slackSchemeAndCase() {
        #expect(LinkRules.split("slack://channel?team=T024BE91L&id=C024BE91L")?.url
            == u("slack://channel?team=T024BE91L&id=C024BE91L"))
        #expect(LinkRules.split("HTTPS://Example.com/x")?.url == u("HTTPS://Example.com/x"))
    }

    @Test func unknownSchemesAreText() {
        #expect(LinkRules.split("ftp://files.example.com/a") == nil)
        #expect(LinkRules.split("javascript:alert(1)") == nil)
        #expect(LinkRules.split("http://localhost") == nil)
    }
}

@Suite struct LinkHostTests {
    @Test func linearIssueFromSlug() {
        #expect(LinkRules.hostTitle(u("https://linear.app/acme/issue/ENG-482/fix-webhook-retry")) == "ENG-482 Fix webhook retry")
        #expect(LinkRules.hostTitle(u("https://linear.app/acme/issue/eng-482")) == "ENG-482")
        #expect(LinkRules.hostTitle(u("https://linear.app/acme/issue/ENG-9/fix-login-redirect#comment-1")) == "ENG-9 Fix login redirect")
    }

    @Test func linearNonIssueFallsBack() {
        #expect(LinkRules.hostTitle(u("https://linear.app/acme/project/q1-launch-5f2a")) == "linear.app · project/q1-launch-5f2a")
    }

    @Test func githubIssuesAndPulls() {
        #expect(LinkRules.hostTitle(u("https://github.com/apple/swift/issues/42")) == "apple/swift#42")
        #expect(LinkRules.hostTitle(u("https://github.com/acme/web/pull/42")) == "acme/web#42")
        #expect(LinkRules.hostTitle(u("https://github.com/acme/web/pull/42/files")) == "acme/web#42")
        #expect(LinkRules.hostTitle(u("https://www.github.com/acme/web/issues/7#issuecomment-123")) == "acme/web#7")
        #expect(LinkRules.hostTitle(u("https://github.com/acme/web/issues")) == "github.com · web/issues")
    }

    @Test func slackMessages() {
        #expect(LinkRules.hostTitle(u("https://acme.slack.com/archives/C024BE91L/p1733790000123456")) == "Slack message (acme)")
        #expect(LinkRules.hostTitle(u("https://app.slack.com/client/T024BE91L/C024BE91L")) == "Slack message")
        #expect(LinkRules.hostTitle(u("slack://channel?team=T024BE91L&id=C024BE91L")) == "Slack message")
        #expect(LinkRules.hostTitle(u("https://api.slack.com/methods/chat.postMessage")) == "slack.com · methods/chat.postMessage")
    }

    @Test func basecampByKind() {
        #expect(LinkRules.hostTitle(u("https://3.basecamp.com/123/buckets/456/todos/789")) == "Basecamp to-do")
        #expect(LinkRules.hostTitle(u("https://3.basecamp.com/123/buckets/456/messages/789")) == "Basecamp message")
        #expect(LinkRules.hostTitle(u("https://3.basecamp.com/123/buckets/456/card_tables/cards/789")) == "Basecamp card")
        #expect(LinkRules.hostTitle(u("https://3.basecamp.com/123/projects/456")) == "Basecamp")
    }

    @Test func mailIsEmail() {
        #expect(LinkRules.hostTitle(u("message://%3C1A2B3C@mail.gmail.com%3E")) == "Email")
        #expect(LinkRules.hostTitle(u("message:%3Cabc@example.com%3E")) == "Email")
    }

    @Test func fallbackIsLabelAndLastTwoParts() {
        #expect(LinkRules.hostTitle(u("https://www.example.com/blog/2026/12/doot")) == "example.com · 12/doot")
        #expect(LinkRules.hostTitle(u("https://example.com/")) == "example.com")
        #expect(LinkRules.hostTitle(u("https://example.com/menu/caf%C3%A9")) == "example.com · menu/café")
    }

    @Test func hostLabels() {
        #expect(LinkRules.hostLabel(u("https://3.basecamp.com/123/buckets/456/todos/789")) == "basecamp.com")
        #expect(LinkRules.hostLabel(u("message://%3C1A2B3C@mail.gmail.com%3E")) == "Mail")
        #expect(LinkRules.hostLabel(u("slack://channel?team=T1&id=C1")) == "Slack")
        #expect(LinkRules.hostLabel(u("https://acme.slack.com/archives/C1/p1")) == "slack.com")
        #expect(LinkRules.hostLabel(u("https://linear.app/acme/issue/ENG-482")) == "linear.app")
        #expect(LinkRules.hostLabel(u("https://www.github.com/acme/web")) == "github.com")
        #expect(LinkRules.hostLabel(u("https://Docs.Example.com/a")) == "docs.example.com")
        #expect(LinkRules.hostLabel(u("https://notbasecamp.com/a")) == "notbasecamp.com")
    }
}

@Suite struct LinkPageTitleTests {
    @Test func prefersOGTitle() {
        let html = """
        <html><head><title>Ignored</title>
        <meta property="og:title" content="Fix webhook retry · Issue #42 · acme/web">
        </head></html>
        """
        #expect(LinkRules.pageTitle(html: html) == "Fix webhook retry · Issue #42 · acme/web")
    }

    @Test func attributeOrderAndQuotes() {
        #expect(LinkRules.pageTitle(html: "<META content='Q4 plan' property='og:title' />") == "Q4 plan")
        #expect(LinkRules.pageTitle(html: #"<meta name="og:title" content="Named">"#) == "Named")
    }

    @Test func emptyOGFallsToTitle() {
        let html = "<meta property=\"og:title\" content=\"  \"><title lang=\"en\">\n  Release   notes\n</title>"
        #expect(LinkRules.pageTitle(html: html) == "Release notes")
    }

    @Test func decodesEntities() {
        #expect(LinkRules.pageTitle(html: "<title>Tom &amp; Jerry &#8211; &#x201C;Hi&#x201D; &mdash; caf&eacute;&nbsp;x</title>")
            == "Tom & Jerry – “Hi” — caf&eacute; x")
        #expect(LinkRules.pageTitle(html: "<title>a &amp;lt; b</title>") == "a &lt; b")
        #expect(LinkRules.pageTitle(html: #"<meta property="og:title" content="It&#39;s &quot;done&quot;">"#) == #"It's "done""#)
    }

    @Test func nothingToFind() {
        #expect(LinkRules.pageTitle(html: "<html><body>hi</body></html>") == nil)
        #expect(LinkRules.pageTitle(html: "<title> </title>") == nil)
    }
}

@Suite struct LinkLoginTests {
    @Test(arguments: ["Log in", "Sign in · Slack", "Basecamp: Sign in", "Login", "Log in to Linear",
                      "Sign in to GitHub · GitHub", "Slack", "Linear", "  ", "Page not found · GitHub",
                      "Sign in - Google Accounts", "Sign up | Basecamp"])
    func rejected(_ title: String) {
        #expect(LinkRules.isLoginTitle(title))
    }

    @Test(arguments: ["Sign in button broken · Issue #42 · acme/web", "Fix login redirect",
                      "ENG-482 Fix webhook retry", "Slack outage postmortem", "How we log in users: a guide"])
    func accepted(_ title: String) {
        #expect(!LinkRules.isLoginTitle(title))
    }

    @Test func redirectToLoginPath() {
        let asked = u("https://linear.app/acme/issue/ENG-482/fix-webhook-retry")
        #expect(LinkRules.isLoginRedirect(requested: asked, final: u("https://linear.app/login?redirect=x")))
        #expect(LinkRules.isLoginRedirect(requested: asked, final: u("https://accounts.example.com/sso/start")))
        #expect(!LinkRules.isLoginRedirect(requested: asked, final: asked))
        #expect(!LinkRules.isLoginRedirect(requested: asked, final: nil))
        #expect(!LinkRules.isLoginRedirect(requested: asked, final: u("https://linear.app/acme/issue/ENG-482/fix-webhook-retry-v2")))
        #expect(LinkRules.isLoginRedirect(requested: asked, final: u("https://accounts.example.com/oauth/authorize?x=1")))
        let gh = u("https://github.com/nextauthjs/next-auth/issues/42#issuecomment-1")
        #expect(!LinkRules.isLoginRedirect(requested: gh, final: u("https://github.com/nextauthjs/next-auth/issues/42")))
        #expect(!LinkRules.isLoginRedirect(requested: u("http://example.com/authors/jane"), final: u("https://example.com/authors/jane/")))
        #expect(!LinkRules.isLoginRedirect(requested: u("http://example.com/espresso"), final: u("https://example.com/espresso/")))
    }
}

@Suite struct LinkTitleDecisionTests {
    let linear = u("https://linear.app/acme/issue/ENG-482/fix-webhook-retry")
    let github = u("https://github.com/acme/web/issues/42")

    @Test func clipboardTitleWins() {
        #expect(LinkRules.title(clipboard: "Fix webhook retry with backoff", url: linear, fetched: "Other") == "Fix webhook retry with backoff")
    }

    @Test func clipboardThatIsTheURLOrLoginIsIgnored() {
        #expect(LinkRules.title(clipboard: linear.absoluteString, url: linear) == "ENG-482 Fix webhook retry")
        #expect(LinkRules.title(clipboard: "  ", url: linear) == "ENG-482 Fix webhook retry")
        #expect(LinkRules.title(clipboard: "Log in", url: linear) == "ENG-482 Fix webhook retry")
        #expect(LinkRules.title(clipboard: linear.absoluteString + "/", url: linear) == "ENG-482 Fix webhook retry")
    }

    @Test func provisionalIsHostRule() {
        #expect(LinkRules.title(clipboard: nil, url: github) == "acme/web#42")
        #expect(LinkRules.title(clipboard: nil, url: u("https://3.basecamp.com/1/buckets/2/todos/3")) == "Basecamp to-do")
    }

    @Test func goodFetchReplacesHostRule() {
        #expect(LinkRules.title(clipboard: nil, url: github, fetched: "Retry webhooks · Issue #42 · acme/web", finalURL: github)
            == "Retry webhooks · Issue #42 · acme/web")
        let gh = u("https://github.com/nextauthjs/next-auth/issues/42#issuecomment-1")
        #expect(LinkRules.title(clipboard: nil, url: gh, fetched: "OAuth retry · Issue #42 · nextauthjs/next-auth",
                                finalURL: u("https://github.com/nextauthjs/next-auth/issues/42"))
            == "OAuth retry · Issue #42 · nextauthjs/next-auth")
    }

    @Test func loginFetchKeepsHostRule() {
        #expect(LinkRules.title(clipboard: nil, url: linear, fetched: "Log in to Linear") == "ENG-482 Fix webhook retry")
        #expect(LinkRules.title(clipboard: nil, url: linear, fetched: "Linear — plan and build", finalURL: u("https://linear.app/login"))
            == "ENG-482 Fix webhook retry")
        #expect(LinkRules.title(clipboard: nil, url: github, fetched: "Page not found · GitHub") == "acme/web#42")
    }

    @Test func noRuleNoFetchFallsBack() {
        #expect(LinkRules.title(clipboard: nil, url: u("https://example.com/docs/setup")) == "example.com · docs/setup")
        #expect(LinkRules.title(clipboard: nil, url: u("message://%3Cx@y.com%3E")) == "Email")
    }
}
