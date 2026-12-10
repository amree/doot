# App Store prep review

Reviewed commit `68106d4` on 2026-12-10: `docs/appstore/LISTING.md`, `REVIEW_NOTES.md`, `shots.html`, `web/*`, `wrangler.jsonc` and the checklist appended to `docs/RELEASE.md`. Checked against DECISIONS.md, PLAN 12 and M6-EXTRAS.md. Nothing here is deployed or submitted, so "must fix" means before submission.

Counts: 2 must fix, 8 should fix, 5 nits.

## What was checked

- **Character counts, recounted:** name 4 (fallback 16), subtitle 27, keywords 97, promotional text 139, description 2045, review notes 2937. All match the file and are inside Apple's limits.
- **Privacy label.** "Data Not Collected" holds for what is planned: nothing goes to the developer or a partner, and the fetch goes to a site the user chose. The listing, the review notes and the privacy page all disclose the fetch and its off switch, as PLAN 12 asks.
- **The site** was rendered in headless Chrome from `file://`, at 1280 px in dark and light and at 500 px (Chrome will not go narrower headless). The light renders came from a scratch copy with the dark media query switched off, since this Mac is in dark mode. Opened: the home page in both, privacy in light, support in dark. Layout holds. Landmarks (`header`, `nav` with a label, `main`, `footer`), one `h1` per page, heading order, `lang` and image alt text are in place. Contrast was measured on the home page's hero, drawn panel and first cards: 4.9:1 or better, except the pill in should-fix 6 and the tinted "fri" in dark (4.0:1 at 22 px, where 3:1 applies). Not exercised: the site served over HTTP (so the root-relative links, `auto-trailing-slash` and the CSP are checked by reading only), a screen reader, and widths under 500 px.
- **`shots.html`** renders `?n=1..5` at 2880 x 1800 with the checklist's command; the text fits. Shot 2 shows "linear.app" and "3.basecamp.com" and shot 5 is a placeholder box, both as the checklist says.
- **`_headers`** is byte-identical to WorkedEnough's: HSTS, `script-src 'none'`, `frame-ancestors 'none'`, `nosniff`, `no-referrer`. The pages load nothing from another origin and have no scripts, so the CSP should fit (read, not served).
- **WorkedEnough leftovers:** the privacy and support pages share no sentence with WorkedEnough's; the listing shares only field rows that are true of Doot (category, price, copyright, contact, 4+, Data Not Collected). WorkedEnough has no REVIEW_NOTES file to compare. Two things came across with the copy: nit 1 and nit 2.
- **Other companies' names:** a grep for a dozen product names over the listing, notes and site finds none ("browser, chat or issue tracker"). The screenshot placeholders still show them; the checklist already says so.

## Guidelines, by family

- **2.1 (completeness, information needed):** the notes and a recording go in with the first submission, as PLAN 12 planned. Findings: should-fix 3, 5 and 10.
- **2.3 (accurate metadata):** must-fix 1, should-fix 4 and 8. No keyword stuffing otherwise; counts are inside the limits.
- **4.x (design, minimum functionality):** nothing found. Launch at Login is off by default; the app is sandboxed with two entitlements.
- **5.1 (privacy):** must-fix 2 and should-fix 9. The label and the policy URL are right.

## Must fix

### 1. "gtd" in the keywords is someone else's trademark
`docs/appstore/LISTING.md:33`

GTD is a registered trademark of the David Allen Company. Guidelines 2.3.7 and 5.2.1 cover other parties' marks in metadata (cited from memory, not re-read today), and PLAN 12's own rejection table says to keep other companies' names out. Remove it. That frees four characters; "tasks" beside "task" is also wasted, since Apple matches plurals. Suggested: `todo,to-do,task,inbox,today,hotkey,quick entry,checklist,planner,keyboard,list,deadline,due,shortcut` (100 characters).

### 2. The privacy wording promises more than the fetch can yet guarantee
`web/privacy.html` ("The one network request"), `web/index.html` (privacy band), `LISTING.md:66`, `REVIEW_NOTES.md:34`

Three claims: the fetch goes "directly from the link's own website", "nothing goes to … any other service", and with the switch off "no network connections at all". The fetch is planned as `LPMetadataProvider` (PLAN 5) and is not built. That class follows redirects to other hosts, and its `shouldFetchSubresources` defaults to `true` (the SDK header: "Subresources include the icon, image, or video"), which can sit on a CDN or a third party. So "one request, one site" may be false as written, and nobody has measured the off state.

Fix, in M5: set `shouldFetchSubresources = false`; watch the app's connections for a pasted link with the switch on and off (a proxy, or `nettop -p`); then make the words match what was seen. Safer wording now: "from the link's website, and any address it redirects to". Add this to the "Before submitting" list in RELEASE.md, which today asks only for notes and the appearance setting to be confirmed.

## Should fix

### 3. The app opens on Today, not the Inbox
`REVIEW_NOTES.md:25` ("The main window opens on the Inbox"), `:51-52` ("opens on the empty Inbox")

DECISIONS M2: "The app opens on Today". A reviewer following step 1 sees "Nothing due today". Change both lines.

### 4. Small claims that are not what the app does
- "one key removes it" (`LISTING.md:43`, `web/index.html` "one key takes it back"): the chip goes with ⌫ at the start of the field; the app's own hint is "⌘← ⌫ Remove date". Say "you can remove it".
- "Every command has a shortcut and a menu item" (`LISTING.md:62`, `web/index.html`): Open Task, Launch at Login and Fetch Link Titles have no shortcut. Say "Every command is in the menu bar, and nearly all have a shortcut".
- "with Reschedule one key away" (`shots.html`, shot 2): it is ⇧⌘R.
- `LISTING.md:76` says "no third-party SDKs". The app links one open-source package, KeyboardShortcuts, and its checkout has no privacy manifest (PLAN 12 asks to check). Say "no analytics or advertising SDKs".
- "Search finds any task by its title or link" (`LISTING.md:59`, site): the user's decision is that search also matches the note. And it is one plain-text note per task, so "Add a note" rather than "Add notes".

### 5. More than two things are unbuilt, and the checklist names only two
`docs/RELEASE.md` ("Confirm notes and the appearance setting")

Also stated as fact and not built or not checked: link titles and the clipboard title route (M5), search and `⌘F` (M6), Help > Keyboard Shortcuts `⌘/` (support page), "even in full screen" (site; on M3's human list), and the clipboard line on the privacy page (the detect API, M5). List them all, so each sentence is checked against the build it describes.

### 6. The "Coming soon" pill
`web/index.html` (twice), `web/style.css:82`

- White on the faded accent measures 3.3:1 in light and 3.0:1 in dark (17 px semibold, so 4.5:1 applies). The 75% opacity does it.
- It is a `span` with `aria-disabled="true"`, which means nothing without a role. It is a statement, not a control: drop the attribute and the opacity.

### 7. The drawn capture panel is read out as loose text
`web/index.html` (`.stage`)

The `aria-label` is on a plain `div`, so screen readers ignore it and read "Review the launch checklist fri Fri 18 Dec × example.com/launch × ↩ Save …". Add `role="img"` so the label stands for the drawing. The drawing also differs from the app: with a date chip the footer starts with "⌘← ⌫ Remove date".

### 8. "Free." in the description
`LISTING.md:68`

Apple's guidance is to leave price out of the description (the product page shows it), and 2.3.7 names prices in metadata. Low risk, easy to avoid: end on "Requires macOS 27 or later." "No subscription" in the first paragraph can stay.

### 9. The privacy page says nothing about Apple's own reports
`web/privacy.html` ("What the app collects")

"No crash reporting" is true of the app. But if a user has opted in to sharing with developers, Apple sends the developer anonymous crash and usage figures for any App Store app. One sentence saying so keeps "the developer never sees" honest.

### 10. The site must be live before the notes are true
`REVIEW_NOTES.md:27`, recording steps 3 and 10

Step 3 pastes `https://doot.amree.dev` and expects its title. The checklist has "Deploy the site" under "Needs the user" with no order. Say it comes before the recording and the submission, since the privacy and support URLs need it too.

## Nits

- `wrangler.jsonc`: `not_found_handling: "404-page"` with no `web/404.html`, as in WorkedEnough. Add the page or use `"none"`.
- `web/*.html`: the only favicon is an SVG; WorkedEnough ships `favicon.png`. Safari's support for SVG favicons has been poor (from memory); add a PNG. The SVG is also the placeholder icon (M7).
- `web/_headers`: `'unsafe-inline'` in `style-src` is there for seven `style=""` attributes; move them into `style.css` and drop it. `img-src data:` is unused.
- `web/index.html`: the drawing shows "fri" becoming "Fri 18 Dec"; in every app screenshot (today Thursday 10 December) "fri" is the 11th. Use one date.
- `docs/RELEASE.md` lists `ITSAppUsesNonExemptEncryption = NO` as still to do; it is already in `Info.plist:19`.
