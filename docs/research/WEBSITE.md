# Doot website: research and recommendation

Written 2026-12-11. Mockups: [Doot – website mockups](https://claude.ai/artifact/5GRZGnFBFaxmUeouSRyCui) (a Design canvas, eight frames). Nothing in `web/` was changed and nothing was deployed.

How to read the evidence:

- **Mobbin** links are website sections I looked at. Each row says what the section shows, not what the product is known for.
- Searches for **Things, Raycast, Bear and CleanShot** returned other sites (two pages each for Things and Raycast, one for the others). No section is cited for them, and nothing below describes their sites from memory. **Notion Calendar** is on Mobbin under its old name, Cron. **Superhuman** returned blog pages only.
- The mockups use the raw window captures in `docs/appstore/src/` (1800×1200, light and dark), not the composed store shots in `docs/appstore/screenshots/`, which have a headline baked in.
- Copy comes from `docs/appstore/LISTING.md`, `STATUS.md` and the current `web/` pages. The shortcut list is `packages/DootCore/Sources/DootCore/ShortcutMap.swift`, word for word, except that "This window" reads "The shortcuts window".
- The frames were rendered twice: as plain HTML in headless Chrome at 1440 and 390 wide (all eight looked at; light desktop and light mobile Home in full, the dark ones in large part), and on the canvas itself in Chrome (all eight frames present, images loaded, footers visible at the bottom of each). The canvas's sticky notes were seen in place but not read at full size.

## The constraints that decide most of it

The site is static HTML and CSS at doot.amree.dev. `web/_headers` sets `script-src 'none'`, `form-action 'none'`, `img-src 'self'` and `style-src 'self'`. So:

- no waitlist or email form, no theme switch, no accordion or tabs that need a script;
- images are allowed if the site serves them itself, so real screenshots are possible;
- dark mode is `prefers-color-scheme` only, and `<picture>` with a `media` source swaps the screenshot;
- `style-src 'self'` also rules out inline `style=""`. The mockups use inline styles because the canvas needs them. The real pages keep one stylesheet, as `web/style.css` does now.

## Part 1: patterns

### Hero

| Seen | Site | Doot |
|---|---|---|
| Centred headline, one line of support, a button, then a wide product window underneath | [Cron](https://mobbin.com/sites/sections/393edf33-5e37-478c-95f3-ffe6c0100809?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Linear](https://mobbin.com/sites/sections/40a46191-a57a-4bab-9a92-94fc14cad817?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Sketch](https://mobbin.com/sites/sections/911d63f6-cba8-4a11-bc77-0f06b4a648c6?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt.** Doot's window is 3:2 and its text is small. It needs the full column width to be readable. |
| Split hero: text on the left, a small window on the right | [Harvest for Mac](https://mobbin.com/sites/sections/acbf96de-3fd2-4719-b533-939d6dff0b2e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Notion desktop](https://mobbin.com/sites/sections/35ebbbe6-a636-4e4d-b1fc-fe494ff2b3f7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [ClickUp](https://mobbin.com/sites/sections/bfe2a759-6322-49ef-bb82-c3c344d7ed87?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject** for the hero: at half width the window's text is too small to read. WorkedEnough uses a split hero, but its screenshots are small menus that read at that size. Used lower down for the feature rows. |
| Illustration or a coloured backdrop instead of the product | [Craft](https://mobbin.com/sites/sections/f34cc0b7-ec0f-44e7-b188-b2df2f260b92?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Cursor](https://mobbin.com/sites/sections/a7f2c059-5d26-466d-9337-33ab8583c3d4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject.** The app is the picture. A flat indigo tint behind the window is the only backdrop. |
| A black "Download on the Mac App Store" button as the one action | [Harvest for Mac](https://mobbin.com/sites/sections/acbf96de-3fd2-4719-b533-939d6dff0b2e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt at launch.** Not before: the app is not on the store, and Apple's badge is for released apps. |
| The app icon, a headline, the download button and a requirements line as the closing block | [Arc](https://mobbin.com/sites/sections/e9481816-060c-4cb1-9f42-9f209d860fcf?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt** for the "Free." block: icon, one word, the status, "Requires macOS 27 or later". |

### The call to action while the app is "coming soon"

| Seen | Site | Doot |
|---|---|---|
| An email field with "Request access" under the headline | [Cron](https://mobbin.com/sites/sections/393edf33-5e37-478c-95f3-ffe6c0100809?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject**, for the reasons in the next row. |
| "Join waitlist" as the hero button | [Poly](https://mobbin.com/sites/sections/0d05a504-60e0-42f4-9382-bec0b893208a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Pally](https://mobbin.com/sites/sections/a23938b7-a014-4c7d-a31e-b36925fa8b4b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject.** It needs a form (the CSP forbids one) and an email list, on a site whose pitch is "no account, no sign-up". |

Doot shows a **status pill**: a tinted, non-clickable "Coming soon to the Mac App Store" with a small dot, and "Free. No account. Requires macOS 27 or later." under it. The current draft styles the same words as a solid button, which looks clickable and is not. At launch the pill becomes the solid button and nothing else on the page moves.

### Feature sections

| Seen | Site | Doot |
|---|---|---|
| Text beside a framed app window, one feature per row | [Craft](https://mobbin.com/sites/sections/c3ebadf0-dcad-4804-9136-1e179a5a0c57?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [1Password for Mac](https://mobbin.com/sites/sections/ef721721-74e8-4da1-b249-90487c8fc6b1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt**, alternating sides, for the three features that have a screenshot worth showing: Today, dates, links. The image gets two thirds of the row. |
| Three plain text columns, no icons | [Harvest](https://mobbin.com/sites/sections/b498d5ba-071a-407a-b7f6-638d296e9f96?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt** for the small features (three statuses, notes, search). |
| An accordion or tabs that swap one screenshot | [Evernote](https://mobbin.com/sites/sections/72e19c6c-20c1-4974-a71a-257a8bbeccb6?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Monologue](https://mobbin.com/sites/sections/95d0bacc-a156-4b2e-bec3-e274f2196379?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Sketch](https://mobbin.com/sites/sections/a8e27ceb-5766-47e1-922e-e320d5a95fa0?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject.** Needs JavaScript, and hides most of the content. |
| A bento grid of gradient cards | [Pally](https://mobbin.com/sites/sections/80984e57-6167-4c05-ad5a-7f424802c11a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject** the grid and the gradients. Worth noting: its first and largest card is "Fully Local, On Device". Doot gives privacy its own band for the same reason. |

The current draft is a six-card grid with no screenshot anywhere on the page. A grid gives "capture from anywhere" the same weight as "light or dark", and the reader never sees the app.

### Keyboard shortcuts on a web page

| Seen | Site | Doot |
|---|---|---|
| Two large keycaps above a headline | [Linear](https://mobbin.com/sites/sections/038755ae-4b0f-4e25-a7df-dca35d71d6bc?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Perplexity](https://mobbin.com/sites/sections/30314e51-cae2-4049-8cab-46bdd7a0e5c1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt the keycap**, smaller. It is the site's one decorative motif: in the hero sentence, as step 1 and step 3 under the hero, beside each feature, and on the views list (`⌘1` to `⌘5`). Perplexity's "One shortcut" framing is step 1. |
| A list with the action on the left and its keys on the right | [Height](https://mobbin.com/sites/sections/4e5c5305-92d0-4c89-a570-b6eaae3dbdcb?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt** for the eight shortcuts on Home. The Shortcuts page puts keys first, as the app's own shortcuts window does. |
| A feature card that says "keyboard shortcuts" and shows a photo of a keyboard | [Pally](https://mobbin.com/sites/sections/80984e57-6167-4c05-ad5a-7f424802c11a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject.** Show the keys. |

No site in the results had a full shortcut reference as a marketing page. Doot gets one (`/shortcuts`) because the keyboard is the product, and because the page is a plain HTML rendering of a table the app already has.

### Privacy pages

| Seen | Site | Doot |
|---|---|---|
| A large title, the date directly under it, and an opening in plain words before any heading | [mymind](https://mobbin.com/sites/sections/6c5b12b1-4fff-4e90-82be-3719038d6919?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt.** The title is the claim itself: "Doot collects nothing about you." |
| "Last modified" in a left rail beside the text | [OpenAI](https://mobbin.com/sites/sections/ce7147fe-721f-4130-9a24-3ecc4d74b829?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt the rail**: the date and an "On this page" list of anchor links. Its legal register is rejected. |
| Unbroken legal text, numbered clauses, defined terms | [Figma](https://mobbin.com/sites/sections/7ce3cd87-d6da-4661-8f9a-c17c8ba5f8bc?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Cake Equity](https://mobbin.com/sites/sections/e9d91524-7c45-425d-8601-5a99670b5a99?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Deel](https://mobbin.com/sites/sections/f88179b1-7922-439f-a069-0e14958eb2e1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject.** Doot's page is short because there is little to say. |

Added on top: a four-fact "short version" box before the detail (data collected: none; no account; stored on your Mac; one network request you can turn off). The body text is the current `web/privacy.html`: it was reviewed already (DECISIONS, the link-fetch entries). One sentence changes, because the date moves from the foot of the page to the rail: "the date below" becomes "the date at the top of this page".

### Support and FAQ

| Seen | Site | Doot |
|---|---|---|
| Questions with their answers open, beside a side rail | [Webflow](https://mobbin.com/sites/sections/eb890715-f051-4902-91f9-c79a999b895a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt.** Seven short answers, all visible, so the browser's own search finds them. |
| A contact card next to the questions | [Sketch](https://mobbin.com/sites/sections/bbca5e2f-31ab-4cd5-ad88-977dd43bef77?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt the card** (the email address and "one person reads it"). Its grid of categories is for a product with hundreds of articles. |
| An accordion | [Framer](https://mobbin.com/sites/sections/730a5df5-9e08-4386-a23d-e7004ed290f2?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Miro](https://mobbin.com/sites/sections/f95e3332-4b53-47c0-a980-ae8105f481b6?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject** for now. `<details>` would work without a script, but hiding seven answers saves nothing. Revisit past a dozen questions. |

### Footers

| Seen | Site | Doot |
|---|---|---|
| A closing call to action, then a small footer | [Cycle](https://mobbin.com/sites/sections/60044a93-0808-4d2c-903b-136e2289d709?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt**: the "Free." block, then one row. |
| One quiet row of four links and nothing else | [Cron](https://mobbin.com/sites/sections/70860eac-7868-47fe-8c45-300f911ef622?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt.** |
| Four or five columns of links | [ToDesktop](https://mobbin.com/sites/sections/e182cf94-4363-4964-ae63-16b5b7791961?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Monologue](https://mobbin.com/sites/sections/bd6f7404-a506-44ad-ae32-b3ac1991252b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject.** Doot has three links. One row: the name, Shortcuts, Privacy, Support, "No analytics on this site. Nothing to consent to.", the copyright line. |

### Dark mode

| Seen | Site | Doot |
|---|---|---|
| A near-black ground (not pure black), hairline borders in place of shadows, the product window slightly lighter than the page | [Linear](https://mobbin.com/sites/sections/f1148b2c-af7e-451c-a2a4-3f8740f58596?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Linear, ⌘K](https://mobbin.com/sites/sections/038755ae-4b0f-4e25-a7df-dca35d71d6bc?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Adopt**: `#15151C` ground, `#22222C` cards and keycaps, white-at-11% rules. |
| A site that is dark only | Linear, [Framer](https://mobbin.com/sites/sections/523be569-ca5a-4248-988e-290df8703278?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | **Reject.** The app follows the system, and so does the site. Each appearance shows the matching screenshot. |

## Part 2: the recommendation

One direction: **quiet, like the app.** A near-white ground (`#FBFBFF`), indigo `#5B5BD6` as the only accent, the system font, hairline rules, real window screenshots on a flat indigo-tinted stage, and keycaps as the one decorative motif. No illustration, no gradient, no animation, no web font.

### Pages

Five pages, the same header on each (the icon and name, then Shortcuts, Privacy, Support) and the same one-row footer.

**Home** (`/`), top to bottom:

1. Hero, centred: "A to-do list for Mac", the headline "Write it down without leaving what you're doing.", one sentence with `⌥` `Space` and `Return` as keycaps, the status pill, the requirements line, then the capture-panel screenshot at 1040 px.
2. Three steps on one line: `⌥ Space` Open the panel; `call the bank fri` Type the task; `Return` Press Return (with `⇧ Return` and `Esc`).
3. Three alternating rows, each with a screenshot and one or two shortcuts: Today ("Due, late, and started. In one list."), dates ("Type "fri". Get Friday.", the Upcoming view), links ("Paste a link, get a title.").
4. "One place for every task": the five views, each with its sentence from the listing and its key, `⌘1` to `⌘5`. Then three cards: Todo, in progress, done; A note on every task; Search everything.
5. "Never reach for the mouse.": eight shortcuts in two columns and a link to the full list.
6. The privacy band, tinted: "Your tasks stay on your Mac.", the link-fetch paragraph, six "No ..." facts, a link to the privacy page.
7. The icon, "Free.", the pill again.

**Shortcuts** (`/shortcuts`, new): the eight groups of `ShortcutMap.swift` in two columns, keys first. One `<table>` per group.

**Privacy** (`/privacy`): a left rail (last updated, "On this page"), the claim as the title, the short-version box, then the current text.

**Support** (`/support`): a left rail (the email card, the list of questions), then seven open answers. Two are new: "I deleted a task by mistake" (Undo, then Recently Deleted for 30 days) and "Is there sync, or an iPhone app?" (no).

**404**: "Not found", one sentence, and the four pages as rows drawn like the app's task rows.

### What changes from the current `web/` draft

- The hero shows the real app instead of a drawn panel, and is centred instead of split.
- The six-card grid becomes three screenshot rows plus three cards.
- "Four places" and `⌘1`–`4` become five views and `⌘1`–`⌘5`: the draft predates Recently Deleted.
- The "coming soon" button becomes a pill that does not look clickable.
- Shortcuts gets a page and a place in the header.
- Privacy and Support gain a rail and a summary. Their wording stays.

### Tokens

| | Light | Dark |
|---|---|---|
| Ground | `#FBFBFF` | `#15151C` |
| Text | `#1D1D1F` | `#F5F5F7` |
| Secondary text | `#5C5C61` | `#AEAEB2` |
| Accent (button, icon) | `#5B5BD6` | `#5B5BD6` |
| Accent text and links | `#4646B8` | `#A3A3F7` |
| Tint (pill, privacy band, code) | `#EEEEFB` | `#20203A` |
| Screenshot stage | `#E9E9F8` | `#1E1E2E` |
| Card and keycap | `#FFFFFF` | `#22222C` |
| Rule | black at 9% | white at 11% |

Type: the system stack already in `web/style.css`. Headline 72 px / 1.04 / -0.03em at 700 (40 px on a phone); section titles 44 px (30); lead text 21 px (18); body 17 px (16). The column is 1120 px wide; reading pages are 700 px.

### Notes for whoever builds it

- Screenshots have transparent rounded corners. Use `filter: drop-shadow()`, not `box-shadow`, or the shadow is a square.
- Serve each screenshot with `<picture><source media="(prefers-color-scheme: dark)" srcset="...dark...">`, with `width` and `height` set, and `loading="lazy"` below the hero. Ten PNGs at 1800×1200 are 220 to 380 KB each; resize to 1600 wide or convert to WebP, with a 800-wide `srcset` entry for phones.
- On a phone the full window is about 350 px wide and its text is too small to read. Wrap each image in a link to the full-size file, or crop the phone source to the part that matters (the panel, the list). The mockup shows the uncropped window.
- The rows stack with `flex-wrap` alone in the mockup; text comes first on a phone in every row.
- `web/_headers` needs no change. `scripts` or the Makefile that builds the site must copy the screenshots into `web/img/`.
- The Shortcuts page repeats `ShortcutMap.swift`. Either generate it from the map in `make site`, or add a core test that fails when the two differ. By hand it will drift.

## Decisions for the user

1. **Real screenshots or a drawn panel in the hero?** A comment in `web/style.css` says the panel was drawn "so the page needs no screenshots". Default: **real screenshots**. They show the actual app in both appearances, and `img-src 'self'` allows them. Cost: about 1 MB of images in `web/img/` and a step to refresh them when the UI changes (`make store-shots` already produces the sources).
2. **Is the Shortcuts page generated or written by hand?** Default: generated in `make site` from `ShortcutMap`, or failing that a test that compares the two.
3. **Before launch, a pill or nothing?** Default: the pill. A `mailto:` "tell me when it ships" link is possible without a form, but it starts a list to maintain; left out.
