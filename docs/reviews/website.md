# Website review (pre-publish)

Reviewed `da68c2f` on 2026-12-11: `web/**`, `wrangler.jsonc`, `docs/SITE.md`, `scripts/shortcuts-page.py`, `scripts/site-images.sh` and the Makefile `site` target, before the first deploy to doot.amree.dev. Nothing was edited or deployed. The domain does not resolve yet, so everything about the live site (headers, 404 handling, what Cloudflare adds) is unchecked and listed under "Check right after the first deploy".

Counts: 2 must fix, 6 should fix, 8 nits.

## What was checked and holds

- **Feature claims.** Every claim on the five pages was read against CHANGELOG.md, STATUS.md, LISTING.md and DECISIONS.md, and the ones that name a thing in the app against the source: five views and ⌘1–⌘5, one home per task, Upcoming's sections up to Later (`Views.swift`), three statuses, the note, search over title, note and link with finished tasks, 30 days in Recently Deleted and ⌘⌫ to recover, ⇧Return and Esc in the panel, the removable date chip, ⌘O, Launch at Login, Fetch Link Titles in Settings and the Doot menu, Help → Keyboard Shortcuts (⌘/), macOS 27 (`project.yml`, both `Package.swift`), Free, the bundle ID in the container path (`project.yml:47`; the store is `Application Support/Doot/Doot.store` inside it). No claim is of something not built.
- **Shortcuts page.** `python3 scripts/shortcuts-page.py --check` passes: the page matches `ShortcutMap.swift`. The script was run and skimmed, not read line by line: it reads the Swift file, escapes what it writes, writes only `web/shortcuts.html` and touches no network.
- **Privacy page against the fetch code** (`LinkFetch.swift`, `LinkRules.swift`, `Drafts.swift:351`, `Capture.swift:134`, `DraftViews.swift:101`): HTML only and nothing the page refers to; redirects followed; Safari's User-Agent with "Doot/1.0" and no macOS build; no cookies sent or stored (ephemeral session, no cookie store, accept policy never); pasted links, and typed ones at the space after them (both go through the one gate, `attach`); no fetch when the clipboard carried a title; nothing at all with the setting off (the DNS lookup is inside the same gate); localhost, `.local`, numeric addresses and names that resolve to private addresses not fetched (the code also skips `.lan`, `.internal`, `.home.arpa` and single-label hosts, which the page does not need to list); the clipboard asked only "is there a link" when the panel opens and read only on ⌘V. The Apple paragraph (opt-in sharing with developers, off means none) matches how Apple's reports work as far as I know; the System Settings path is from memory, so open the pane once and compare. The link fetch is the app's only network code. The limit of this check: it is the code read and one replica request (must-fix 1). Nobody has yet watched a real fetch with `nettop` or checked the clipboard alert (STATUS 9 and 10), so the page goes public ahead of that.
- **Screenshots.** Looked at 12 of the 16 PNGs and the favicon; the other four (`dark-capture-phone`, `dark-today-phone`, `dark-card-link-phone`, `light-upcoming-phone`) are crops the script makes from sources whose full image was viewed. Hosts shown: `doot.amree.dev`, `intranet.example.com`, `shop.example.com`. No company, product or person's name in any task. The embedded metadata is pixel sizes and "Screenshot": no paths, no user name.
- **Other names in the copy.** Only Apple's (Mac, macOS, Mac App Store, Safari, iPhone, System Settings) and Cloudflare, each used to say something true. The "Coming soon" pill is plain text, not Apple's badge, which is right before the app is available.
- **One script, nothing from elsewhere** (updated for `d3064e1`; at `da68c2f` there was no script at all). The only script is `/theme.js`, loaded by `<script src>` in each page's head: see "Theme switch" below. No inline `<script>`, `<style>`, `style=`, event attributes, forms, iframes or `<base>`; the stylesheet's only `url()`s are the three `/img/theme-*.svg` mask icons, and it has no `@import` or `@font-face`; fonts are the system's. Every `href`, `src` and `srcset` is root-relative; the only other scheme is `mailto:support@amree.dev`.
- **Headers.** The CSP (`default-src 'self'`, `script-src 'self'` since `d3064e1` (it was `'none'`), `object-src 'none'`, `style-src 'self'`, `img-src 'self'`, no framing, no base, no forms) matches what the pages need. HSTS is one year with `includeSubDomains` and no `preload`, which is sensible for a subdomain.
- **What would be published.** `wrangler.jsonc` has no `main` (assets only), one custom-domain route, and `assets.directory: web`. `web/` holds 25 files, all tracked, no dotfiles and nothing ignored by git: five pages, the stylesheet, the favicon, 17 images and `_headers` (which Cloudflare applies and does not serve). 692 KB. Nothing from `docs/`, `.git` or the rest of the repo is reachable.
- **Links.** `python3 -m http.server` on `web/`, every `href`, `src` and `srcset` of the five pages fetched: 20 files return 200, the three extensionless links (`/shortcuts`, `/privacy`, `/support`) have their `.html` file, all eight `#` anchors on the privacy page and the six on the support page have their `id`. 0 broken.
- **404.** `404.html` exists, loads, and its links and assets are root-absolute, so it works at any depth. The Python server answers an unknown path with its own 404, so `not_found_handling: 404-page` itself can only be checked live.

## Theme switch (`d3064e1`, reviewed 2026-12-11 before its deploy)

Counts: 0 must fix, 1 should fix, 4 nits. Read from the code and the CSS; not opened in a browser, so the four theme and system pairs below are reasoned from the selectors, not seen.

- **`theme.js` does only what it says.** 23 lines, parses (`node --check`). It reads and writes one `localStorage` key, `theme` (System removes it), sets or removes `data-theme` on `<html>`, adds the `js` class, and keeps `aria-pressed` on the three buttons. The stored value is used only if it is exactly `light` or `dark`, so nothing from storage reaches the page as markup. No network call, no cookie, no `eval`, no `innerHTML`, no other storage; storage errors (private windows) are caught.
- **The CSP is otherwise as strict.** Only `script-src` changed, `'none'` to `'self'`. No inline script or event attribute exists in the five pages, and none would run. The mask icons are three static SVGs with no script or outside reference, allowed by `img-src 'self'`. One consequence: a Cloudflare feature that injects a script from the site's own `/cdn-cgi/` path would now be allowed to run where before it was blocked. The live site today has none (`curl … | grep -c -E 'email-protection|cdn-cgi|cloudflareinsights'` prints 0, and no `Set-Cookie`); run that check again after this deploy.
- **Privacy page and footer stay true.** "This website" now says the browser keeps the Light or Dark choice in local storage on the device, never sends it, and that the site stores nothing else: that is what the script does. "No fonts or scripts from anywhere else" is right, since the one script is the site's own. "Nothing to consent to" holds: a display preference the visitor sets is the kind of storage that needs no consent. The date reads 11 December 2026.
- **No flash, no wrong picture.** The script is blocking in `<head>` ahead of the stylesheet, so `data-theme` is set before the first paint; `pageshow` covers a page restored from the back-forward cache. The selectors give the right tokens and the right screenshot in all four cases (system light or dark, crossed with Light or Dark chosen) and in System; `color-scheme` follows the choice. The hidden picture is `display: none` and lazy, so it is not downloaded.
- **The switch is usable without sight or a mouse.** Real `<button>`s in a labelled group ("Theme"), each with a text name and `aria-pressed`, a visible focus ring, 30 px targets, hidden entirely without JavaScript. The icon colours pass contrast in both themes.

### Should fix

1. **The chosen button is marked only by a faint tint** (`web/style.css`, `.theme-switch button[aria-pressed="true"]`). In light, `--tint` on the page background is about 1.1:1, and the icon goes from grey to indigo, which are close in lightness. A sighted reader with low vision cannot tell which of the three is on. Give the pressed one `color: var(--ink)` or a 1 px ring in `--accent-ink`.

### Nits

- In Windows forced-colours mode the icons, drawn as a masked `background`, may vanish and leave three blank buttons (the names remain for screen readers). `@media (forced-colors: active) { .theme-icon { background: ButtonText; forced-color-adjust: none } }`. Few visitors to a Mac app's site.
- The hero image is now `loading="lazy"`, so the largest picture on the page starts a little later. It is the price of not fetching the hidden variant.
- Another tab already open keeps its theme until it is reloaded (no `storage` listener). Not worth a line of script.
- Pressing the button that is already on leaves it on, which is right, though toggle buttons usually turn off; a radio group would describe it more exactly. Fine as it is.

## Must fix

### 1. "Nothing else goes with it" is not true: the request carries your language list
`web/privacy.html`, "The one network request", last bullet

The page says "Like any web request, it sees your IP address. Nothing else goes with it: not your tasks, not who you are." The fetcher sets `Accept` and `User-Agent` and leaves the rest to URLSession, which adds `Accept-Language` from the Mac's preferred languages. Measured with the same session configuration against `nc -l`:

```
Accept: text/html
Accept-Language: en-US,en;q=0.9
Accept-Encoding: gzip, deflate
User-Agent: …
```

A language list is a small thing, but the sentence is absolute and the page's whole job is to be exact. Fix one of two ways: say it ("…it sees your IP address and your Mac's preferred languages. Nothing else…"), or make it true in the app by setting a fixed `Accept-Language` on the request, with a test next to the User-Agent one. The words are the faster fix before going public.

### 2. The home privacy band leaves out redirects
`web/index.html`, the "Yours alone" band

"Doot downloads just that page's HTML from the link's website" reads as: only that site is contacted. A short link or a moved page sends the request to another site, and the app follows it. The privacy page and the listing both say so ("following any redirects"); `docs/reviews/appstore.md` item 2 made this same wording a must-fix and named this band among its places; the listing and the privacy page were fixed, the band was not. Add the three words here: "…from the link's website, following any redirects, to read its title".

## Should fix

### 1. "No crash reporting" on the home page, with no word about Apple's reports
`web/index.html`, the six facts beside the band

Ruling: "No analytics" and "No crash reporting" are true of the app, the band links to the privacy page, and that page explains Apple's opt-in reports well. So this is not a must-fix. But "No crash reporting" is the one fact a reader could later find contradicted: with "Share with App Developers" on, Apple does send the developer crash reports for Doot. Drop that item (five facts still fill the list) or make it "No crash reporter in the app".

### 2. The date: set it to the day the page goes public
`web/privacy.html`, "Last updated 10 December 2026"

Ruling: not misleading as it stands. The policy's substance last changed on 10 December (`f214de7`); `da68c2f` on the 11th added "The short version", which restates it, and reworded the "Changes" sentence. But the page first exists publicly on the 11th, and must-fix 1 changes its wording anyway. Set the date to the day it is deployed with that fix.

### 3. Pasting doot.amree.dev will not give the title the screenshot shows
`web/index.html:13` (`og:title` "Doot") and `:7` (`<title>`), `web/img/*-card-link*.png`, `scripts/store-shots.drive:77`, `docs/appstore/REVIEW_NOTES.md:32`

The link screenshot, on the site and in the store, shows the pasted link becoming "Doot: capture todos from anywhere". The live page will give something else: the app prefers `og:title`, so a fetch returns just "Doot"; a paste from Safari carries the `<title>`, "Doot — a to-do list you can reach from any app". The App Review recording pastes this very link, so the reviewer may see a task called "Doot" (or the long title, if the clipboard carries one). Make the page agree with the picture: set `og:title` (and, if wanted, `<title>`) to "Doot: capture todos from anywhere", or pick the title you want and re-take the shot.

### 4. An untracked file in `web/` would be published
`wrangler.jsonc`, `.gitignore:1`

Wrangler uploads whatever is in `web/` when it runs, tracked or not. `.DS_Store` is in `.gitignore`, so one made by opening the folder in Finder never shows in `git status` and may still be uploaded (it lists the folder's file names). Add `web/.assetsignore` with `.DS_Store`, or have `make site` stop when `git status --porcelain --ignored web` prints anything.

### 5. No trademark line for Apple's names
All pages, footer

The site uses Mac, macOS, Mac App Store, Safari and iPhone correctly but gives Apple no credit, which Apple's guidelines ask for. One small footer line covers it, along the lines of "Mac, macOS, Safari and iPhone are trademarks of Apple Inc. Mac App Store is a service mark of Apple Inc." The wording is from memory: take the exact line from Apple's trademark guidelines.

### 6. The site announces the name before the name is reserved
STATUS.md "Still needs a human", item 3

"Coming soon to the Mac App Store" under the name Doot goes public while the app record does not exist, and LISTING.md keeps a fallback name in case Doot is taken. Create the app record first (minutes in App Store Connect), then deploy. Not checked here: whether another product already trades as Doot.

## Check right after the first deploy

None of this can be seen from the repo. Each is one command; the first three decide whether the privacy page's "This website" section is true.

1. **Cloudflare rewriting the pages.** Email Address Obfuscation (on by default for a zone, as far as I know; whether it touches a Worker's static assets is not something I could confirm) replaces `mailto:` addresses with a script, which this CSP blocks: the support address could then show as "[email protected]" on the two pages Apple checks. An injected analytics beacon would contradict the footer. `curl -s https://doot.amree.dev/support | grep -c -E 'email-protection|cdn-cgi|cloudflareinsights'` must print 0. If not, turn the feature off for the zone or the hostname.
2. **Cookies.** `curl -sI https://doot.amree.dev/ | grep -i set-cookie` must print nothing (bot protection can add `__cf_bm`).
3. **Headers and 404.** The loop in `docs/SITE.md` (200 for four pages, 404 for `/nope`, the CSP), plus `curl -sI http://doot.amree.dev/ | head -3` for the redirect to HTTPS, which is a zone setting and not in `_headers`.
4. **Other hostnames.** Workers → doot → Settings → Domains & Routes: no workers.dev or preview URL serving the same site. With a route set the default is off; confirm it.
5. **Support mail.** amree.dev has Cloudflare Email Routing MX records; send a test message to `support@amree.dev` and see it arrive. The address is on two pages and in the listing.

## Nits

- `web/privacy.html`: "stops once it has the title" is really "stops at the end of the page's head, or after 512 KB". "Reads only the start of the page" is closer.
- `web/index.html`: the headline "Never reach for the mouse." beside "nearly all have a shortcut" in the next line. Real key presses are still on the human list (STATUS 7 and 8).
- `web/index.html`, Links: "browser, chat or issue tracker" promises the page's title for pages behind a login, where the app gets it only when the clipboard carries it; the support page says so honestly. Same wording as the listing.
- `web/index.html`: "finds any task" in search leaves out deleted ones (by design, DECISIONS). Fine as marketing; say nothing more.
- `web/_headers`: add `object-src 'none'` to the CSP (today it falls back to `'self'`, which is harmless).
- No `og:image`, so a shared link has no picture; `img-src 'self'` does not stop one, since the reader's app fetches it.
- `web/img/dark-capture*.png`: the typed "fri" is not tinted in the dark capture as it is in the light one, and the phone crop of the hero shows clipped fragments ("5", "leted") at its edges.
- `Makefile:127`: `npx -y wrangler@4` runs whatever 4.x is newest with the Cloudflare login. Pin the version as `KeyboardShortcuts` is pinned. `web/img/icon.svg` also ships its design comments; harmless.
