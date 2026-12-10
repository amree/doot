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
        #expect(LinkRules.split("http://intranet/page") == nil)
        #expect(LinkRules.split("mailto:me@example.com") == nil)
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
            == "Tom & Jerry – “Hi” — café x")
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
                      "Sign in - Google Accounts", "Sign up | Basecamp",
                      // every login word and product name
                      "Log on", "SignIn", "Sign-in · Acme", "Sign on", "Single sign-on", "SSO", "Please sign in",
                      "Log In or Sign Up", "Authentication required", "Not Found", "404", "403 Forbidden",
                      "Forbidden", "Access denied", "Just a moment...", "Attention Required! | Cloudflare",
                      "Basecamp", "GitHub", "Google", "Gmail", "Notion", "Jira", "Figma", "Atlassian",
                      // prefixes and separators
                      "Login to Acme", "Sign in with Google", "Sign in – Acme", "Sign in — Acme", "Sign in • Acme",
                      "Notion – The all-in-one workspace", "Notion | Where teams and agents work together",
                      "Linear — plan and build"])
    func rejected(_ title: String) {
        #expect(LinkRules.isLoginTitle(title))
    }

    @Test(arguments: ["Sign in button broken · Issue #42 · acme/web", "Fix login redirect",
                      "ENG-482 Fix webhook retry", "Slack outage postmortem", "How we log in users: a guide",
                      "Not found: user avatar · Issue #4 · acme/web", "SSO: migrate to Okta · Issue #12 · acme/web",
                      "404 · handle missing pages · Pull Request #3", "Log in to Heroku fails with 2FA · Issue #9",
                      "Sign in with Apple broken", "Login - redesign the form",
                      "GitHub - acme/web: Fix things"])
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
        // PLAN 5: a clipboard title is used and the search stops; no login check.
        #expect(LinkRules.title(clipboard: "Login: fix redirect", url: linear, fetched: "Real fetched") == "Login: fix redirect")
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

@Suite struct LinkReviewFixTests {
    // MARK: split

    @Test func markdownLinkKeepsLabel() {
        let s = LinkRules.split("see [the doc](https://example.com/doc) now")
        #expect(s?.url == u("https://example.com/doc"))
        #expect(s?.text == "see the doc now")
    }

    @Test func linksInsideWordsAndMarkup() {
        #expect(LinkRules.split("note:https://example.com/a")?.url == u("https://example.com/a"))
        #expect(LinkRules.split("*https://example.com/a*")?.url == u("https://example.com/a"))
        #expect(LinkRules.split("`https://example.com/a`")?.url == u("https://example.com/a"))
    }

    @Test func everyLinkLeavesTheText() {
        let s = LinkRules.split("https://a.com/x https://b.com/y")
        #expect(s?.url == u("https://a.com/x"))
        #expect(s?.text == nil)
        #expect(LinkRules.split("- https://example.com/a")?.text == nil)
        #expect(LinkRules.split("read https://a.com/x and https://b.com/y")?.text == "read and")
    }

    @Test func trailingPunctuationEachKind() {
        for (paste, want) in [("x https://a.com/b; and", "https://a.com/b"), ("x https://a.com/b: and", "https://a.com/b"),
                              ("“https://a.com/b”", "https://a.com/b"), ("‘https://a.com/b’", "https://a.com/b"),
                              ("[https://a.com/b]", "https://a.com/b"), ("{https://a.com/b}", "https://a.com/b"),
                              ("https://a.com/x(y)z]", "https://a.com/x(y)z"), ("https://a.com/x[y]", "https://a.com/x[y]")] {
            #expect(LinkRules.split(paste)?.url == u(want), "\(paste)")
        }
    }

    @Test func mailAngleFormAndBareSchemes() {
        #expect(LinkRules.split("message:<abc@example.com>")?.url.absoluteString == "message:%3Cabc@example.com%3E")
        #expect(LinkRules.split("slack://") == nil)
        #expect(LinkRules.split("dev http://localhost:3000/x")?.url == u("http://localhost:3000/x"))
        #expect(LinkRules.split("dev http://127.0.0.1:3000/x")?.url == u("http://127.0.0.1:3000/x"))
    }

    @Test func manyClosingBracketsIsFast() {
        let paste = "https://a.com/" + String(repeating: ")", count: 40_000)
        let t = ContinuousClock().measure { #expect(LinkRules.split(paste)?.url == u("https://a.com/")) }
        #expect(t < .milliseconds(500))
    }

    // MARK: host rules

    @Test func githubNeedsANumber() {
        #expect(LinkRules.hostTitle(u("https://github.com/acme/web/issues/new")) == "github.com · issues/new")
        #expect(LinkRules.hostTitle(u("https://github.com/acme/web/pull/new/branch")) == "github.com · new/branch")
        #expect(LinkRules.hostTitle(u("https://github.com/acme/web/issues/+5")) == "github.com · issues/+5")
    }

    @Test func lookalikeHostsFallBack() {
        #expect(LinkRules.hostTitle(u("https://notslack.com/archives/C1/p1")) == "notslack.com · C1/p1")
        #expect(LinkRules.hostTitle(u("https://notbasecamp.com/todos/1")) == "notbasecamp.com · todos/1")
    }

    @Test func basecampEveryKind() {
        let base = "https://3.basecamp.com/123/buckets/456/"
        #expect(LinkRules.hostTitle(u("https://basecamp.com/123/buckets/456/todos/1")) == "Basecamp to-do")
        #expect(LinkRules.hostTitle(u(base + "todolists/1")) == "Basecamp to-do list")
        #expect(LinkRules.hostTitle(u(base + "documents/1")) == "Basecamp document")
        #expect(LinkRules.hostTitle(u(base + "uploads/1")) == "Basecamp file")
        #expect(LinkRules.hostTitle(u(base + "schedule_entries/7/occurrences/20261210T000000Z")) == "Basecamp event")
        #expect(LinkRules.hostTitle(u(base + "todolists/12/todos/789")) == "Basecamp to-do")
        #expect(LinkRules.hostTitle(u(base + "todos/789/edit")) == "Basecamp to-do")
        #expect(LinkRules.hostTitle(u("https://basecamp.com/1234567/projects/89-launch/todos/123-write-copy")) == "Basecamp to-do")
    }

    @Test func gmailIsEmail() {
        #expect(LinkRules.hostTitle(u("https://mail.google.com/mail/u/0/#inbox/FMfcgzQXJtest")) == "Email")
    }

    // MARK: cleaning

    @Test func cleanStripsControlAndBidiAndCaps() {
        #expect(LinkRules.clean("a\u{0}b\u{202E}c\u{2066}d") == "a bcd")
        #expect(LinkRules.clean("one\ntwo\tthree") == "one two three")
        #expect(LinkRules.clean(String(repeating: "A", count: 1_000_000))?.count == 300)
        #expect(LinkRules.clean("👩‍💻 dev") == "👩‍💻 dev")
        #expect(LinkRules.clean("\u{7}\u{202E}") == nil)
    }

    @Test func everyTitleIsCleaned() {
        let gh = u("https://github.com/acme/web/issues/42")
        #expect(LinkRules.title(clipboard: nil, url: gh, fetched: String(repeating: "A", count: 1_000_000)).count == 300)
        #expect(LinkRules.title(clipboard: String(repeating: "B", count: 1_000_000), url: gh).count == 300)
        #expect(LinkRules.title(clipboard: nil, url: gh, fetched: "a\u{0}b\u{202E}c") == "a bc")
        #expect(LinkRules.pageTitle(html: "<title>&#0;nul &#x202E;rtl</title>") == "nul rtl")
        #expect(LinkRules.hostTitle(u("https://example.com/a/%0A%0Ainjected")) == "example.com · a/ injected")
        #expect(LinkRules.hostTitle(u("https://linear.app/acme/issue/ENG-482/%0Aevil%E2%80%AEtxt")) == "ENG-482 eviltxt")
        #expect(LinkRules.hostTitle(u("https://example.com/" + String(repeating: "a", count: 3000))).count == 300)
        #expect(LinkRules.split("fix \u{202E}this https://a.com/x")?.text == "fix this")
    }

    // MARK: pages

    @Test func caseInsensitiveTags() {
        #expect(LinkRules.pageTitle(html: "<TITLE>Upper</TITLE>") == "Upper")
        #expect(LinkRules.pageTitle(html: #"<meta PROPERTY="OG:TITLE" CONTENT="Caps">"#) == "Caps")
        #expect(LinkRules.pageTitle(html: "<meta property=og:title content=Bare><title>t</title>") == "Bare")
    }

    @Test func quotedGreaterThanAndLookalikeTags() {
        #expect(LinkRules.pageTitle(html: #"<meta property="og:title" content="a > b">"#) == "a > b")
        #expect(LinkRules.pageTitle(html: "<titles>no</titles><title>yes</title>") == "yes")
        #expect(LinkRules.pageTitle(html: #"<metadata property="og:title" content="no"><title>yes</title>"#) == "yes")
    }

    @Test func stopsAtHeadEnd() {
        #expect(LinkRules.pageTitle(html: "<head></head><body><svg><title>Close icon</title></svg>") == nil)
        #expect(LinkRules.pageTitle(html: "<head><title>Real</title></head><svg><title>Close</title></svg>") == "Real")
    }

    @Test func onlyTheFirst256KBIsRead() {
        let pad = String(repeating: " ", count: 300 * 1024)
        #expect(LinkRules.pageTitle(html: pad + "<title>late</title>") == nil)
        #expect(LinkRules.pageTitle(html: "<title>early</title>" + pad) == "early")
    }

    @Test func everyEntity() {
        let html = "<title>&#X41;&#65; &lt;&gt;&apos;&quot; &ndash;&mdash;&middot;&hellip;&bull; &lsquo;&rsquo;&ldquo;&rdquo;&laquo;&raquo; &copy;&reg;&trade;</title>"
        #expect(LinkRules.pageTitle(html: html) == "AA <>'\" –—·…• ‘’“”«» ©®™")
    }

    @Test func loginInEitherTitleRejectsThePage() {
        // GitHub's login page: a marketing og:title over "Sign in to GitHub".
        #expect(LinkRules.pageTitle(html: #"<title>Sign in to GitHub · GitHub</title><meta property="og:title" content="Build software better, together">"#) == nil)
        // Notion's 404: <title>Notion with a tagline og:title.
        #expect(LinkRules.pageTitle(html: #"<title>Notion</title><meta property="og:title" content="Notion | Where teams and agents work together">"#) == nil)
    }

    @Test(arguments: [
        "<title>x " , "<meta ", "<meta content=\"", "<meta>", "<title><title></title", "&amp;&#x41;&lt", "<a href='x'>",
    ])
    func hostilePageIsFast(_ unit: String) {
        let html = String(repeating: unit, count: 1_000_000 / unit.utf8.count)
        _ = LinkRules.pageTitle(html: html)  // warm up
        let t = ContinuousClock().measure { _ = LinkRules.pageTitle(html: html) }
        #expect(t < .milliseconds(500), "\(unit): \(t)")
    }

    // MARK: redirects and status

    @Test func loginRedirectByPathWordsAndHost() {
        let asked = u("https://example.com/docs/42")
        for final in ["https://example.com/wp-login.php", "https://example.com/Login.aspx", "https://example.com/signin.html",
                      "https://example.com/account/log-in", "https://example.com/saml2/idp", "https://accounts.google.com/ServiceLogin",
                      "https://login.example.com/", "https://auth.example.com/u/x", "https://example.com/users/sign_in",
                      "https://example.com/sign-in", "https://example.com/auth/x", "https://example.com/saml/x",
                      "https://example.com/oauth/authorize", "https://example.com/Login"] {
            #expect(LinkRules.isLoginRedirect(requested: asked, final: u(final)), "\(final)")
        }
        let gh = u("https://github.com/acme/auth/issues/3")
        #expect(!LinkRules.isLoginRedirect(requested: gh, final: u("https://github.com/acme/auth/issues/3?x=1")))
        #expect(LinkRules.isLoginRedirect(requested: gh, final: u("https://github.com/login")))
        #expect(!LinkRules.isLoginRedirect(requested: u("https://example.com/log/in/guide"), final: u("https://example.com/log/in/guide/")))
        #expect(!LinkRules.isLoginRedirect(requested: u("https://a.example.com/x"), final: u("https://identity.example.com/x")))
        for final in ["https://example.com/blog/how-to-login", "https://example.com/oauth-guide", "https://example.com/docs/auth",
                      "https://example.com/blog/sign-of-things-in-2026", "https://example.com/whats-new-in-v2/change-log",
                      "https://example.com/docs/42-log-in-flow", "https://id.example.com/article/5"] {
            #expect(!LinkRules.isLoginRedirect(requested: asked, final: u(final)), "\(final)")
        }
        // Same login host on both ends is not a redirect to a login.
        #expect(!LinkRules.isLoginRedirect(requested: u("https://accounts.example.com/billing"), final: u("https://accounts.example.com/billing/")))
    }

    @Test func badStatusFallsBack() {
        let gh = u("https://github.com/acme/web/issues/42")
        #expect(LinkRules.title(clipboard: nil, url: gh, fetched: "Real", status: 200) == "Real")
        #expect(LinkRules.title(clipboard: nil, url: gh, fetched: "Real", status: 204) == "Real")
        #expect(LinkRules.title(clipboard: nil, url: gh, fetched: "Sorry, we don't have anything", status: 404) == "acme/web#42")
        #expect(LinkRules.title(clipboard: nil, url: gh, fetched: "Oops", status: 503) == "acme/web#42")
        #expect(LinkRules.title(clipboard: nil, url: gh, fetched: "Moved", status: 301) == "acme/web#42")
        #expect(LinkRules.title(clipboard: nil, url: gh, fetched: "Just a moment...") == "acme/web#42")
    }
}

@Suite struct LinkReReviewTests {
    @Test func longTokensStayInTheLink() {
        let long = "https://example.com/" + String(repeating: "a", count: 302)
        #expect(LinkRules.split(long)?.url.absoluteString == long)
        #expect(LinkRules.split(long)?.text == nil)
        let jwt = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9."
            + String(repeating: "eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIn0", count: 10)
            + ".SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c"
        let magic = "https://app.example.com/verify?token=" + jwt
        #expect(LinkRules.split(magic)?.url.absoluteString == magic)
        let b64 = String(repeating: "QUJDREVGR0hJSktMTU5PUFFSU1RVVldYWVo", count: 18)
        let s = LinkRules.split("see https://example.com/d/\(b64) today")
        #expect(s?.url.absoluteString == "https://example.com/d/\(b64)")
        #expect(s?.text == "see today")
    }

    @Test func extensionStopsAtMarkup() {
        #expect(LinkRules.split(#"<a href="https://example.com/x">link</a>"#)?.url == u("https://example.com/x"))
        let md = LinkRules.split("[a](https://a.com/x)[b](https://b.com/y)")
        #expect(md?.url == u("https://a.com/x"))
        #expect(md?.text == "a b")
        #expect(LinkRules.split("「https://a.com/x」です")?.url == u("https://a.com/x"))
    }

    @Test func wrappersGoWithTheLink() {
        #expect(LinkRules.split("see https://example.com/a_b_.")?.text == "see")
        #expect(LinkRules.split("compare https://a.com/x, https://b.com/y.")?.text == "compare")
        #expect(LinkRules.split("read <https://example.com/a?b=1>")?.text == "read")
        #expect(LinkRules.split("note:https://example.com/a")?.text == "note")
        #expect(LinkRules.split("ask (\"https://a.com/x\") and go")?.text == "ask and go")
    }

    @Test func linksComeOutInTextOrder() {
        #expect(LinkRules.split("message:%3Ca@b.com%3E https://x.com/y")?.url.absoluteString == "message:%3Ca@b.com%3E")
        #expect(LinkRules.split("MESSAGE:%3Ca@b.com%3E")?.url.absoluteString == "MESSAGE:%3Ca@b.com%3E")
    }

    @Test func pairedBracketsCountedDown() {
        #expect(LinkRules.split("https://a.com/x(y)))")?.url == u("https://a.com/x(y)"))
    }

    @Test func nonASCIINumberIsNotAnIssue() {
        #expect(LinkRules.hostTitle(u("https://github.com/acme/web/issues/%D9%A4%D9%A2")) == "github.com · issues/٤٢")
    }

    @Test func cleanEveryBidiMarkAndBounds() {
        #expect(LinkRules.clean("a\u{202A}b\u{202B}c\u{202C}d\u{202D}e\u{2067}f\u{2068}g\u{2069}h") == "abcdefgh")
        let marks = "e" + String(repeating: "\u{301}", count: 10_000)
        #expect((LinkRules.clean(marks)?.unicodeScalars.count ?? 0) <= 4000)
        #expect(LinkRules.clean(String(repeating: " ", count: 5000) + "late") == "late")
    }

    @Test func pageDetails() {
        #expect(LinkRules.pageTitle(html: #"<meta property="og:title" content="a" content="b">"#) == "a")
        let long = String(repeating: "x", count: 3000)
        #expect(LinkRules.pageTitle(html: "<title>\(long)</title>")?.count == 300)
        #expect(LinkRules.pageTitle(html: "<title>Caf&eacute; menu &Uuml;ber &frac12; &sup2; &euro;</title>") == "Café menu Über ½ ² €")
        #expect(LinkRules.pageTitle(html: "<title>&iexcl;&iquest;&times;&yuml;</title>") == "¡¿×ÿ")
    }

    @Test func threeSegmentsAtMost() {
        #expect(LinkRules.isLoginTitle("Page not found · GitHub · GitHub"))
        #expect(!LinkRules.isLoginTitle("Page not found · GitHub · GitHub · GitHub"))
    }

    @Test func redirectAloneKeepsHostTitle() {
        let linear = u("https://linear.app/acme/issue/ENG-482/fix-webhook-retry")
        #expect(LinkRules.title(clipboard: nil, url: linear, fetched: "Acme workspace", finalURL: u("https://linear.app/login"))
            == "ENG-482 Fix webhook retry")
        #expect(LinkRules.title(clipboard: nil, url: linear, fetched: "Acme workspace", finalURL: linear) == "Acme workspace")
    }

    @Test func hugePasteIsBounded() {
        let paste = String(repeating: "é https://a.com/x ", count: 20_000)
        let t = ContinuousClock().measure { #expect(LinkRules.split(paste)?.url == u("https://a.com/x")) }
        #expect(t < .seconds(2))
    }
}

@Suite struct PasteboardTitleTests {
    @Test func urlNameThenWebURLsWithTitles() {
        #expect(LinkRules.pasteboardTitle(urlName: "Fix retry", urlsWithTitles: nil) == "Fix retry")
        #expect(LinkRules.pasteboardTitle(urlName: nil, urlsWithTitles: [["https://a.com"], ["A page"]]) == "A page")
        #expect(LinkRules.pasteboardTitle(urlName: "https://a.com", urlsWithTitles: [["https://a.com"], ["A page"]]) == "A page")
        #expect(LinkRules.pasteboardTitle(urlName: "  ", urlsWithTitles: [["https://a.com"]]) == nil)
    }
}

@Suite struct CanOpenTests {
    @Test func onlyStoredSchemes() {
        #expect(LinkRules.canOpen(URL(string: "https://a.com")!))
        #expect(LinkRules.canOpen(URL(string: "message://%3Ca@b%3E")!))
        #expect(!LinkRules.canOpen(URL(string: "file:///Applications/Calculator.app")!))
        #expect(!LinkRules.canOpen(URL(string: "javascript:alert(1)")!))
    }
}
