# Doot: plan for a minimal, local-only macOS todo app

Status: plan only. No code or Xcode project exists yet. The directory was empty when this was written (2026-12-10).

What was actually checked on this Mac (macOS 27.2.1, Xcode 27.2, Swift 6.4.2): the toolchain versions, the `NSDataDetector` results in section 6, the pasteboard detect API and the absence of a hotkey API in the macOS 27.2 SDK headers, the `KeyboardShortcuts` release tag, and the SF Symbol names in section 11. Everything else is design based on documentation and experience. Points that carry real risk are marked **verify** with the milestone where they get tested.

Decisions already made by the user (2026-12-10) and built into this plan:

- Latest stack only; old macOS versions do not matter.
- Capture is clipboard plus paste. No Accessibility-based grabbing of selected text.
- Dock app only, no menu bar item. The global hotkey panel stays.
- The name should be playful.
- Mockups will be made in Canva from the brief in section 9.

## 1. Summary

Doot is a single-user Mac app that keeps tasks in a local SwiftData store and nothing else: no account, no server, no sync. Its main job is fast capture. A global hotkey opens a small floating panel over any app; you type or paste, a date phrase like "fri" becomes a deadline, a pasted link becomes a readable title, and Enter saves. A plain main window then shows the tasks by time (Inbox, Today, Upcoming) with three statuses (Todo, In progress, Done). Tasks from Basecamp, Linear, Slack, mail and browsers all arrive the same way: copy the link, press the hotkey, paste. The app is sandboxed from the first commit so a later Mac App Store submission needs no rework.

## 2. Name

Chosen: **Doot** (working name, picked by the user on 2026-12-10). It is "do it" squashed into one word, and also a silly little horn sound: the noise of a task being dealt with. Four letters, one syllable. Plonk was the earlier recommendation; the tables below are kept as history.

| Name | Why | Clash check (web search, Dec 2026) |
|---|---|---|
| **Plonk** | Drop a task down and move on. Sounds like the action. | One listing found: "Plonk: AR TV Screen Sizer" (iPhone and iPad, unrelated). No Mac app found. |
| Doot | "Do it" squashed into a word; also a silly horn sound. | No listing found. Runner-up. |
| Plop | Same idea as Plonk, softer. | No Mac app found. Reads slightly childish. |
| Dibs | "Call dibs" on a task. | Crowded: several iPhone apps named Dibs, and "Dibs Mobile" runs on Mac. |
| Pounce | Jump on a task. | Crowded: pet photo editor, cat app (both run on Mac), an AI agent app, games. |
| Bonk | Knock a task on the head. | Crowded: many iPhone apps, some run on Mac. |
| Boop | A light tap to add a task. | Rejected: "Boop" is an established Mac developer tool on the Mac App Store. |
| Tada | The sound of finishing something. | Rejected: "To Dos: TA-DA!" is a todo app that runs on Mac. |

Also checked and dropped: Magpie (a Mac screen capture app and a "save now, work later" notes app use it), and from an earlier, less playful round, Tack (a Mac app named Tack and the Tack GPS apps exist), Docket and Kept (both are existing task apps).

Limits of the check: these were web searches, not a trademark search and not an App Store Connect name reservation. App Store names are unique across iOS and macOS, so the listing may need a suffix such as "Doot: Quick Todo". Reserve the name early (milestone 0).

## 2b. More name candidates

A second round, after Plonk and Doot did not settle it. Twelve survivors from a pool of about 60 (about 40 of them checked), ranked. Top 3: **Fwip**, **Flump**, **Thunk**.

1. **Fwip** is the sound of the capture panel itself: hotkey, paste, fwip, gone. Four letters, nothing else found with the name.
2. **Flump** is the cleanest of the lot: no app found, and `flump.app` does not resolve. It is Plonk's lazier cousin.
3. **Thunk** has the best double meaning (the sound of a task landing, and programmer slang for work deferred until later), at the cost of two unrelated neighbours.

| # | Name | Angle | Why it fits | Clash findings (Dec 2026) |
|---|---|---|---|---|
| 1 | **Fwip** | Sound of capturing | The flick of a task leaving your head and landing in the list. One syllable, four letters. | **None.** No Mac or iOS listing found. `fwip.app` and `fwip.com` both resolve, so the domain needs a variant. |
| 2 | **Flump** | Sound of dropping | To flump is to drop down heavily and stop caring. Soft and silly; says "dump it here". | **None.** No Mac or iOS listing found. `flump.app` does not resolve; `flump.com` does. |
| 3 | **Thunk** | Sound of landing; programmer pun | A task lands with a thunk. A thunk is also a deferred computation, which is what a todo is. | **Low.** No Mac App Store listing. One iPhone listing uses it as a suffix ("Loyalty Card & Rewards · Thunk"), and a web note tool called Thunk Notes exists. `thunk.app` resolves. |
| 4 | **Whomp** | Sound of finishing | The satisfying hit of moving a task to Done. | **None.** No Mac or iOS listing found (closest: WompDeck DJ). `whomp.app` resolves. |
| 5 | **Wodge** | Small object | British for a thick lump of something: this week's wodge of tasks. | **None.** No Mac or iOS listing found. `wodge.app` does not resolve; `wodge.com` resolves. |
| 6 | **Hoick** | Verb of grabbing | To hoick is to yank something up abruptly, like pulling a link out of Slack. | **Low.** No Mac or iOS listing. hoick.io is a customer feedback business tool (web only). `hoick.app` does not resolve; `hoick.com` is for sale. |
| 7 | **Tuduu** | Pun on "to do" | "To do" said in a sing-song voice. Says what the app is without the word "todo". | **Low.** No exact listing, but the neighbourhood is busy: TuduList and Tudutu (iPhone todo apps) and a hobby web project named TuDuu. `tuduu.app` does not resolve. |
| 8 | **Snaffle** | Verb of grabbing | To snaffle is to grab something quickly before it gets away. Seven letters, the longest here. | **Low.** No Mac App Store listing. Two unrelated iPhone apps: "Snaffle: Word Steal" (game) and "Snaffle: Horse Riding Tracker". `snaffle.app` resolves. |
| 9 | **Lob** | Verb of tossing | Lob it in and move on. Three letters, the shortest here. | **Low.** No Mac App Store listing. Three unrelated iPhone apps: "Lob - One Shot" (game), "The Lob" and "LE LOB" (both sports). Lob (lob.com) is a direct mail automation company, a different field. `lob.app` resolves. |
| 10 | **Zonk** | Made-up sound | Zonk a task on the head. Same family as Bonk, without Bonk's crowd. | **Low,** the busiest of the twelve. No Mac App Store listing, but six iPhone apps carry the word, including an exact-name "Zonk!" (health and fitness), two dice games and Zonk Marketplace. None is a task app. `zonk.app` resolves. |
| 11 | **Bimble** | Small, aimless verb | To bimble is to wander along at an easy pace: a todo app that does not nag. Weaker link to capture. | **Low.** No Mac App Store listing. One iPhone app, "Bimble Step Streak" (fitness). `bimble.app` resolves. |
| 12 | **Pootle** | Small, aimless verb | To pootle is to potter along. Fun to say, but the least connected to quick capture. | **Low.** No Mac or iOS listing. Pootle is an open source web translation server, known among developers. `pootle.app` resolves. |

Also checked and dropped as high clash: Yoink (established Mac drag-and-drop app), Fling ("Fling - Quick Capture Notes" on the Mac App Store), Didit, Dunnit, Doozy and Todoodle (each has a todo app of the same name), Dunzo (a Productivity listing of the same name), Nudge (many reminder apps, several on Mac), Blip, Pling, Plink and Chuck (crowded, some on Mac or in Productivity), Toodle (a Mac app named Toodle-oo), Thwip (a soundboard app that runs on Mac, plus an iPhone app). Kerplop came back clean but is too close to Plop to count as new.

How the check was done: one web search per name, plus the App Store search API (US store, Mac and iOS) and a DNS lookup for the `.app` and `.com` domains. "Resolves" means the domain has name servers; "does not resolve" is not proof that it is unregistered. "No Mac App Store listing" means no native Mac listing; whether the iPhone apps named above can also be installed on Apple silicon Macs was not checked. All twelve got both App Store lookups; the API rate-limited later lookups, so about 20 names from the pool were never checked and are not listed. The limits in section 2 apply here too.

## 3. Architecture

### 3.1 Data model

One model. It is called `TodoItem`, not `Task`, because `Task` collides with Swift concurrency.

| Field | Type | Notes |
|---|---|---|
| `id` | `UUID` | Stable ID. |
| `title` | `String` | Always user-editable. |
| `statusRaw` | `String` | Backs `status`. Stored raw so `#Predicate` can filter on it. |
| `dueDay` | `Int?` | A calendar day, not an instant: year, month and day stored as yyyymmdd (`CalendarDay` in DootCore). A task due 12 Dec is due 12 Dec in any time zone. `nil` = no date. (Decided 2026-12-10; was "start of day in the user's calendar", which made every date a day early after travelling west.) |
| `url` | `URL?` | The source link (https, `message://`, `slack://` and so on). ⌘O opens it; a click on its chip or host label edits it (section 3.5). |
| `createdAt` | `Date` | Secondary sort key. |
| `completedAt` | `Date?` | Set when status becomes Done, cleared otherwise. |
| `note` | `String` | Plain text under the title (M6); "" = none. |
| `deletedAt` | `Date?` | Set when the task is deleted (it moves to Recently Deleted with every other field kept), cleared by Recover. Optional, so stores from before it migrate with no step (user request 2026-12-10). |
| `plannedDayRaw` | `Int?` | The day it is planned for (`plannedDay`, yyyymmdd; Things' "When"; 1.1, DECISIONS 2026-12-15). On or before today the task is in Today, whatever its due date. nil = not planned. 1.1 sets only today ("Plan for Today", ⌘T); the field allows another day later. |
| `sortIndex` | `Double?` | Its place among the tasks with its due day, once moved by hand (1.1, DECISIONS 2026-12-14). nil: by creation time, so a store from before keeps its order (lightweight migration). A move writes the moved rows only (a key between the neighbours'); a used-up gap renumbers that day's group. |
| `leftInbox` | `Bool` | Sorted out of the Inbox: with no date the task is in Anytime (1.1, DECISIONS 2026-12-14). Set by Move to Anytime, a typed or given date, and clearing a date; cleared by Move to Inbox. Default `false`, a lightweight migration that keeps older undated tasks in the Inbox. |

```swift
enum Status: String, Codable, CaseIterable { case todo, inProgress, done }
```

Left out on purpose: tags, projects, priorities, subtasks, recurrence, reminders, time of day. (Manual ordering was left out until 1.1: see `sortIndex` above.)

### 3.2 Targets

| Target | Purpose |
|---|---|
| `Doot` (app, `apps/Doot`) | Main window, capture panel, Settings, the SwiftData model and store. Kept thin. |
| `DootCore` (package, `packages/DootCore`) | Pure logic with no SwiftUI or SwiftData: date parser, link title rules, login-page check, view date ranges, sort order. |
| `DootCoreTests` | Swift Testing, one test per stated rule. Run with `make test`. |

The split follows WorkedEnough ("testable by default", section 13.1). No extensions and no App Group. One process reads and writes the store, which sits in the app's sandbox container.

### 3.3 App lifecycle

- A normal Dock app: one main `Window` scene and a `Settings` scene. No menu bar item.
- Closing the main window does not quit (`applicationShouldTerminateAfterLastWindowClosed` returns false), so the hotkey keeps working. Clicking the Dock icon reopens the window. Quit is Cmd-Q or the Dock menu.
- The capture panel is an AppKit `NSPanel` hosting a SwiftUI view, owned by an `NSApplicationDelegateAdaptor` delegate.
- Launch at login is an off-by-default toggle in Settings using `SMAppService.mainApp`. Without it the hotkey does nothing until the app is first opened after a restart.

### 3.4 Views and statuses (decided)

Sidebar, in order and in three groups: **Inbox** | **Today, Upcoming, Anytime** | **Done, All, Recently Deleted**, `⌘1`–`⌘7` (open question 19, decided 2026-12-10; RESEARCH Part 6; Recently Deleted added by user request 2026-12-10; Anytime and All by user decision 2026-12-14, DECISIONS).

- **One home per task.** Every open task is in exactly one of Inbox, Today, Upcoming and Anytime, taken in this order: In progress is Today, whatever its date; planned for today (or a day gone by) is Today (1.1); no date is Inbox, or Anytime once sorted out of it (`leftInbox`); due today or earlier is Today; anything later is Upcoming. The four sidebar counts add up to the open tasks, which is All's count.
- **Inbox**: tasks not yet sorted, "dumped, may need editing" (Things, OmniFocus). A capture with no date phrase lands here, and so does ⌘N in Inbox, Done, All and Recently Deleted. Subtitle "Not sorted yet".
- **Anytime**: undated tasks sorted out of the Inbox. **Move to Anytime** (Task menu, ⇧⌘M) in the Inbox and **Move to Inbox** (the same item and key) in Anytime move the selection, multi-select too, in one undo step; the rows leave the view at once and the selection goes to the next row (not the "kept in place" rule: the point is clearing the Inbox). Rows dragged onto the Inbox or Anytime sidebar item move there too, a dated task losing its date. Giving a task a date sorts it, so clearing the date later (⇧⌘D) sends it to Anytime, not back to the Inbox; a capture with a typed date is sorted too. ⌘N in Anytime adds there. Subtitle "No date". Its rows, and All's, show how long ago an open task was added once it is a week old ("3w", "2mo", "1y"; grey metadata; VoiceOver "added 3 weeks ago"; DECISIONS 2026-12-15).
- **All**: every open task, dated or not, as an overview: the Inbox first (user request 2026-12-15), then In progress, Overdue (with Reschedule), Today, Upcoming as one section by date (the date on the row), Anytime. Done and Recently Deleted are not in it. Every row action works as elsewhere; Move toggles an undated task between Anytime and the Inbox (anything still in the Inbox wins in a mixed selection) and leaves dated ones alone. A task finished here stays dimmed in place until the day ends. Its count is every open task. Subtitle "Every open task".
- **Planned (1.1, user decision 2026-12-15; Things' "When")**: one deadline, one plan. ⌘T or bare T (Task > Plan for Today, also a row in the date popover) plans the selection for today, or takes it off Today when all of it is planned; one undo step. A planned task is in Today, merged into Today's own section (no section of its own), and rolls over day to day; being planned never makes it overdue, its due date still can (then it is under Overdue). Its row says "Planned" unless it has a due date, which wins. Planning sorts a task out of the Inbox; taking an undated one off Today leaves it in Anytime. Done clears the plan once its day is over (Space twice the same day keeps it); Recover keeps it; starting a task never plans it. "Due today" is the date popover's Today preset; ⇧⌘T stays Due Tomorrow. Typing "today" in a new task stays a due date.
- **Today's own section is one manual-order group** (due today and planned rows together; coordinator decision 2026-12-15); Overdue and In progress keep their per-day groups.
- **Today's headers show their open count** (1.1): "In progress 2", "Overdue 3", "Today 5". Overdue rows go one at a time with Due Tomorrow (⇧⌘T, the context menu) as well as all at once with Reschedule.
- **Today**: In progress, then a red "Overdue" section with a Reschedule action (moves them all to today), then today's tasks. Overdue and In progress tasks are in Today only. The Today count is the not-done rows Today shows (decided 2026-12-10).
- **Upcoming**: one list from tomorrow on, in sections This Week, Next Week, This Month, Next Month, Later. They do not overlap: each takes what the one before it left (This Week is tomorrow to the end of the week, This Month what is left of the month after next week, and so on), so a section can be empty, and an empty section is not drawn. Each header has its range in grey ("14 – 20 Dec", "January"; Later has none). Each row shows its date at the right ("Fri", "Mon 14", "Mon 4 Jan"). No day headers, no count per section. Week boundaries follow the system's first-weekday setting.
- **In progress**: every In progress task shows in an "In progress" section at the top of Today, whatever its date, and nowhere else. Its row shows its date ("Wed 16", or "No date"); a date of today goes without saying.
- **Done**: a task marked Done stays in its one home, dimmed and struck through, until the end of that day. The Done view lists all completed tasks, newest first.
- **Recently Deleted** (trash symbol, with a count of everything in it), as in Notes, Reminders and Photos. Deleting a task (⌫, ⌘⌫, the menus) moves it here with every field; ⌘Z undoes that. A deleted task is in no other view, count, search or overdue check, and it is read only: no status, date, card or link until it is recovered. Rows are last deleted first and show the days left ("30 days" on the day it was deleted, "1 day" on the last); 30 days after deletion it is purged, at launch or when the calendar day changes (once per day; never on a clock or time zone change), skipping tasks an undo step still names, so the undo history is untouched. **Recover** (⌘⌫ here, as Finder's Put Back; Edit menu, right-click) puts it back in its home view by the rule above, with every field, and the window stays in Recently Deleted (undoable). **Delete Immediately…** (⌫ or ⌥⌘⌫ here, right-click) and **Empty Recently Deleted…** (⇧⌘⌫ from any view, Edit menu, the view's Empty toolbar button) are permanent, after a confirmation sheet naming what goes (Return deletes, Esc cancels); the sheet deletes exactly what it named, every other command waits while it is up, and the undo history is cleared. Search in Recently Deleted ("Search Recently Deleted") finds only deleted tasks; anywhere else it leaves them out. ⌘N there adds to the Inbox. Rules: `RecentlyDeleted`, `ViewRules`, `ListState` in DootCore.
- **Setting status**: clicking the status circle toggles Done (the Mac checkbox convention, the one deliberate exception to section 3.5's "the value does what the chip does"). S (or Task > Status…, Shift-Cmd-S, or the card's status chip) opens the status popover: 1, 2, 3 pick Todo, In progress, Done. Every status also has a Task menu command by position, as Linear's: Mark as Todo (Option-Cmd-1), Mark as In Progress (Option-Cmd-2) and Mark as Done (Option-Cmd-3) (DECISIONS 2026-12-14; before that Cmd-K, Shift-Cmd-K, Option-Cmd-K). The right-click menu on a row offers the same three. With the list focused, Space toggles Done and P toggles In progress.
- **Manual order** (1.1, user decision 2026-12-14, Things-style): rows sort by due day, then by hand. Drag a row (or the selection) within its section, with the list's drop line, or ⌥⌘↑ ⌥⌘↓ (Task > Move Up, Move Down); one undo step, "Move". Undated sections (Inbox, Anytime) are fully manual; dated ones (Today, Overdue, Upcoming's ranges, In progress) stay grouped by date and the order applies among the tasks due the same day: a drop onto another day changes nothing. All reorders the same order as the home views. Done, Recently Deleted and search results are not reordered. A new task still lands last in its group. A status change that moves a task to another section (started, or back to Todo) lands it last there (user decision 2026-12-15); a new date, Inbox/Anytime and Recover drop its place (by creation time).
- **Adding inline** ("+ New task" at the bottom of a list) gives the new task a date that keeps it in the view: Inbox and Anytime none, Today today, Upcoming tomorrow (Upcoming's first day). In Done and All it goes to the Inbox (All stays shown). The new task's card is the capture panel's draft (same title field, date chip and key hints; user rule, one implementation): a date typed in the title wins over the view's, and Return then shows the task in its view (DECISIONS, M4.5 review fixes and user feedback).

### 3.5 Properties (the standard, user decision 2026-12-14)

Every property of a task (status, date, link; the note is the card's body, not a property) is handled the same way. Other sections point here; DECISIONS 2026-12-14 has the reasons and the gaps.

1. **Chip.** The open card always shows it; with no value it is an "Add …" placeholder chip ("Add date", "Add link"). Clicking the chip opens the property's popover. **A new task too** (since 2026-12-14, Linear's pills): the capture panel and the ⌘N card show a row of pills under the title, Status, Date and Link, empty ones dim, each opening the same popover on the draft (gap closed).
2. **Popover.** A small editor: Return saves, Esc cancels, the value can be cleared from it, each change is one undo step.
3. **One key.** A menu command (Task menu, with a ⌘ chord) opens the same popover from a selected row or the open card, and the row's context menu has it too. Bare letter keys come with the Linear shortcut round.
4. **Text shortcuts only while creating.** Typed dates and pasted links fill properties in the capture panel and a ⌘N card only; editing a saved task's title never changes its properties.
5. **On a closed row** the value shows (unless the section header already says it, as a date under Today or a Done day), and clicking it does what the chip does. The status circle is the one exception: it toggles Done (the Mac checkbox).

Keys are shown wherever they can be (user request 2026-12-15): context-menu items show their primary key, the popovers a key footer, and controls a Linear-style hover tooltip with keycaps (only the keys that work there), all from `ShortcutMap`.

The link is the first property built to it: chip, the link popover (URL field, Remove Link, Open, Get Page Title and then "Use title: …" when Fetch Link Titles is on; a page is fetched only for a pasted link or that button), Task > Edit Link… `⌘L` for exactly one saved task, "Add Link…" / "Edit Link…" in the context menu, the host label on a row opens the popover; ⌘O (and O) still open the link itself. The ⌘N card keeps its draft link chip. The date follows it (its empty chip reads "Add date" since this round). Status follows it since the Linear round (the chip and S / ⇧⌘S open the status popover; the row's circle stays a Done toggle on purpose). Move is not aligned yet (DECISIONS 2026-12-14).

## 4. Capture mechanisms

The realistic picture: the Linear, Slack and Basecamp desktop apps are web views with no share sheet. The one route that works in every app is **copy link, press hotkey, paste**, and by the user's decision that is the only capture route in v1.

**In v1**

| Mechanism | How it works |
|---|---|
| Global hotkey + capture panel | See section 7. Type a task, or paste. |
| Paste a link or text into the panel | Paste is a user action, so no pasteboard privacy prompt. A link gets a title (section 5). Plain text becomes the title. |
| Clipboard hint when the panel opens | `NSPasteboard.detectPatterns(for:)` with the `probableWebURL` pattern (macOS 15.4+; Swift `detectedPatterns(for: [\.probableWebURL])` in the 27.2 SDK) reports that a web link is on the clipboard without reading it. The panel then shows "Link on clipboard: press Cmd-V". The content is read only when the user pastes. Built in M5; the header says it does not notify the user, and a person confirms there is no alert (RELEASE). |
| Add in the main window | Cmd-N or "+ New task"; paste works the same there. |

**Not in v1.** These were considered and parked. They are listed with what each would need, most worthwhile first. None is scheduled.

| Mechanism | What it gives | Cost and risk |
|---|---|---|
| App Intents (Shortcuts, Spotlight, Siri) | "Add task" from Shortcuts and automation. | Small. No entitlement. |
| Custom URL scheme (`doot://add?...`) | Adding from Raycast, Alfred, scripts. | Small. Input must be validated. |
| Share Extension | "Doot" in Safari's and other apps' share menus, with the page title supplied by the logged-in page. | A second target, an App Group, and a hand-off of captures to the app. About two days. |
| Services menu | "Add to Doot" on selected text via right-click. This is the sandbox-safe way to get selected text. | Small, but whether it appears in web-view apps like Slack is unverified. |
| Drag onto the window, Dock icon or a menu bar item | Drag a link or text to capture. | Window drop is small. A menu bar drop needs a menu bar item, which was decided against. |
| Mail message links (`message://`) | A task that opens the original email. | A pasted `message://` link already works in v1 as a stored URL. Getting that link out of Mail without scripting is unsolved; scripting Mail needs an Apple Events entitlement and is a review risk. |
| Linear / Slack / Basecamp APIs | Real titles for private pages. | OAuth, tokens and a network dependency for a title you can type. Not worth it. |
| Accessibility API for selected text | Nothing the above cannot do. | **Never.** Not available in the sandbox, and a known rejection cause. |

**Later.** Suggested by the research (RESEARCH.md) and skipped for v1 by the user on 2026-12-10. They are new commands or features, not polish.

| Idea | What it would add |
|---|---|
| Command palette | Fuzzy search over every command. The Help menu search covers most of this. |
| One day later / one day earlier | Option-Cmd-Right and Option-Cmd-Left nudge the selected task's date. |
| Copy Link | Option-Cmd-C copies only the task's link. Cmd-C already copies the title and link. |
| Drag and drop | Dragging links or text onto the window, and dragging tasks between views. |

## 5. Link title resolution

**Service icons (1.1, user decision 2026-12-14).** A link to GitHub, Basecamp, Google Docs, Sheets or Slides, Linear or Slack shows that service's mark instead of the chain, on the row's host label, the card's link chip, a new task's link pill and the link popover. The marks are bundled template images (Simple Icons, CC0; THIRD-PARTY-NOTICES.md), matched from the link's host and path by `LinkService` (exact host or a dot-suffix; on docs.google.com only /document, /spreadsheets, /presentation). Nothing is fetched for them. VoiceOver says "GitHub link" and so on, else "Link".

Goal: a pasted URL becomes a usable title within a second or so, and the user can always overwrite it.

**Order of attempts**

1. **Title already on the clipboard.** When a link is copied from a browser the pasteboard usually carries the page title alongside the URL. If it is there, use it and stop. This beats login walls because the browser was logged in. **Verify** in M5 which browsers and apps supply it.
2. **Per-host URL rule.** Instant, offline, and correct for pages behind a login. Shown immediately as the provisional title.
3. **Network fetch**: a plain `URLSession` GET of the page's HTML only, about 5 second timeout. Replaces the provisional title only if the response is 2xx, the result passes the login-page check, and the user has not edited the title in the meantime.
4. **Fallback**: host plus last path component, for example "basecamp.com · todos/7392".

**URLSession, not LinkPresentation** (decided 2026-12-10, DECISIONS). The fetch is a plain `URLSession` GET of the HTML only: an ephemeral session with no cookies, about a 5 second timeout, the body capped at about 512 KB and read only up to `</head>`, redirects followed only to http and https. `LPMetadataProvider` is not used, because it also fetches icons and images from other hosts, and it gives neither the HTTP status nor both titles, which the login-page check needs. The app decodes the body by the response's charset (no title when that fails); `LinkRules.pageTitle` in `DootCore` reads `og:title`, then `<title>`, and decodes entities. No fetch for `message:` or `slack:` links.

**Login-page check.** Discard a fetched title when the response is not 2xx, when the fetch ended on a login page (a path segment such as `login`, `signin`, `wp-login.php`, a first segment such as `sso` or `oauth`, or a `login.` / `accounts.` host), or when either `og:title` or `<title>` is generic ("Sign in", "Log in", "Just a moment...", "Page not found", or just the product name such as "Slack" or "Linear"). The exact rules are `LinkRules` in `DootCore` (DECISIONS, milestone 5).

**Per-host rules (v1).** A small table of host pattern to function, so adding a service is one entry.

| Host | URL shape | Title produced |
|---|---|---|
| `linear.app` | `/team/issue/ENG-123/fix-login-redirect` | "ENG-123 Fix login redirect" |
| `github.com` | `/owner/repo/issues/42`, `/pull/42` | "owner/repo#42", then the fetched title if the repo is public |
| `*.slack.com` | `/archives/C…/p1733790000123456` | "Slack message (acme)", using the workspace name from the host |
| `3.basecamp.com` | `/123/buckets/456/todos/789` | "Basecamp to-do" (the URL carries no text; user edits) |
| `message://` | any | "Email" (user edits) |

**Editing.** The resolved title is inserted as ordinary text with the cursor at its end, so the user can keep typing ("… fri") or edit it. Cmd-A then typing replaces it. The link is shown as a chip under the field and stored in `url`, not in the title.

**Privacy note.** The fetch goes straight from the Mac to the link's own host. Nothing goes to a server of ours. A Settings toggle "Fetch link titles" (on by default) turns step 3 off, after which the app makes no network requests at all.

## 6. Natural-language dates

Tested `NSDataDetector` on this Mac (Swift 6.4.2, macOS 27.2):

| Input | Detected |
|---|---|
| "tomorrow", "today", "fri", "friday", "next fri", "mon 9am", "dec 20", "12/25", "in 3 days" | Yes |
| "next week", "next month", "eow" | No |
| "may deploy the thing", "read sat report" | No (correctly ignored) |

Design: a pre-pass handles the few phrases the detector misses ("next week" = first day of next week, "next month" = first day of next month, "weekend" = Saturday), then the system's date detector handles the rest, reached through `NSSpellChecker`'s date checking (the same detectors as `NSDataDetector`, but with a reference date, so `now` can be injected; DECISIONS M4). No third-party parser.

Rules:
- Only text the user typed is parsed. Pasted text and resolved link titles are never scanned for dates, so a page title containing "Dec 2026" does not set a deadline.
- Use the last date match in the typed text and show it as a date chip under the field, with the resolved date spelled out ("Fri 11 Dec"). **Departure from the first version of this plan and from the canvas frame** (decided 2026-12-10, user may revisit): the words are not taken out of the field as you type, because "fri" is a date on the way to "friday" and "dec 2" on the way to "dec 24". They stay in the field, drawn in the accent colour, and leave the title when the task is saved.
- Backspace at the start of the field, or clicking the chip's x, removes the chip and clears the date; the words stay in the title (so "Read the Friday report" can stay a title) and are not read as a date again where they stand.
- In a title these are never dates (decided 2026-12-10): numbers with a slash, dash or dot ("24/7", "12/25", "1/2"); phrases that look back ("yesterday", "last tue"); a time on its own ("at 3pm", "9am"); a phrase followed by 's ("next week's sprint goals"). A date with a time ("fri 3pm") sets the day, and the time leaves the title with it.
- The detector returns noon; normalise to start of day. Time of day is dropped in v1.
- The same parser backs the text field in the main window's date popover, where there is no title to protect: it also reads numeric dates, "yesterday", a time alone (today), and "sat" and "sun".
- Tests: the table above becomes the test cases.

## 7. Global hotkey and capture panel

**Hotkey choice: `sindresorhus/KeyboardShortcuts` 3.1.0** (latest tag, checked with `git ls-remote`).

| Option | Sandbox | Verdict |
|---|---|---|
| Carbon `RegisterEventHotKey`, hand-written | Works, no permission prompt | The right underlying mechanism, but we would also write a shortcut recorder control, conflict checks and storage. |
| `KeyboardShortcuts` package | Works; its README says "fully sandboxed and Mac App Store compatible" | **Chosen.** It uses the same Carbon hotkey API and adds a SwiftUI `Recorder` view, UserDefaults storage and conflict warnings. It is the app's only dependency. |
| `NSEvent.addGlobalMonitorForEvents` / `CGEventTap` | Needs Accessibility or Input Monitoring permission | Rejected. Cannot swallow the keystroke, and the permission is a sandbox and review problem. |
| Something newer in the 2026 SDKs | n/a | None. A search of the macOS 27.2 SDK's AppKit headers and SwiftUI interface found no hotkey registration API, and the macOS 27 release notes list none. |

Default shortcut: Option-Space, changeable in Settings (decided 2026-12-10 in M3: Control-Option-Space is the system's "Select next source in Input menu" on the development Mac, so the planned fallback applies; DECISIONS). The package builds in Swift 6 language mode; a real press in the sandboxed build is on the human list (RELEASE.md).

**Panel.** `NSPanel` subclass with `.nonactivatingPanel`, floating level, `canBecomeKey = true`; it joins all Spaces and appears over full-screen apps. It does not activate Doot, so the previous app keeps its place and gets focus back on close. Content is a SwiftUI view on a Liquid Glass background. It closes on Esc and on save; when it loses key status it hides and keeps the typed text for the next open (M5, DECISIONS).

Keys: Return or Cmd-Return saves and closes. Shift-Return saves and keeps the panel open for another task, with the date chip kept and "Added: …" in the footer for a moment. Cmd-V pastes; a link becomes the link chip and the rest of the paste the title. Backspace at the start of the field removes the last chip (the link, then the date). Esc, or the hotkey again, closes and discards. The panel's footer shows the keys that apply: empty, Esc Close; with text or a link, ↩ Save, ⇧↩ Save and add another, Esc Discard; with a chip, ⌘← ⌫ Remove link (or Remove date) in front of those (decided in M4 and M5, DECISIONS).

## 8. UI design

### 8.1 Research findings

Mobbin covers web and iOS apps only, so it has no macOS desktop screens. Coverage for this research:

- Found on Mobbin: Todoist (web), Linear (web), Height (web), ClickUp (web), Superlist (web), Featurebase (web), Things 3 (iOS only), TickTick (iOS only), Raycast (iOS only, not the Mac launcher).
- Not found on Mobbin on either platform: Akiflow, Sunsama. Searches returned other products, so nothing is cited for them.
- Statements about the Mac versions of Things and Raycast are from general knowledge, not Mobbin, and are labelled.

| Pattern | What was seen | Source | What we adopt |
|---|---|---|---|
| Quick add with inline parsing | One text line. "14 Feb" and "p1" are highlighted in place as they are recognised, and the parsed values repeat as removable chips below. Destination and Add button sit in a footer row. | [Todoist quick add](https://mobbin.com/screens/da093dfa-c36e-4ced-99be-c71e2f1e6710?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | One field, with the parsed date and the link shown as removable chips under it. No priority, label or project chips. |
| Create modal with property pills | Title, description, then a single row of small pills (status, priority, assignee) and one primary button. | [Linear new issue](https://mobbin.com/screens/ffa2e456-85c7-4005-b361-de79dc6b6dc7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | The pill row for our two chips. No description field. |
| Today list with overdue | "Overdue" is a collapsible section above today's date header, dates in red, with one "Reschedule" action for the section. Rows are a circle, a title and one small metadata line. | [Todoist Today](https://mobbin.com/screens/e80e5692-9bdd-41ac-81df-25e8dd7e104a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Overdue section at the top of Today with a Reschedule action. Same row anatomy. |
| Overdue section, mobile | Separate "Overdue" and "Today" cards, each with a count; overdue has a "Postpone" action and red dates. | [TickTick Today (iOS)](https://mobbin.com/screens/f5a31490-a933-426d-98d2-00db05c9f458?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Confirms overdue-on-top. |
| Calm list rows | Large view title, checkbox, title, light secondary line, a small red flag and "4d left" for deadlines. Very little chrome. | [Things 3 Today (iOS)](https://mobbin.com/screens/feadd020-045b-477e-b54f-d4c405995a58?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | The overall tone: large title, quiet rows, deadline as short relative text ("Fri", "2d late"). |
| Upcoming grouped by day | A header per day ("11 Feb · Today · Wednesday"), with an add row under each day. | [Todoist Upcoming](https://mobbin.com/screens/4918afbc-6518-4ee7-b35d-503ac490d687?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Superseded (M4.5): Upcoming has one header per range, not per day; Done keeps day headers. |
| Date picker with presets | Presets first (Tomorrow, Later this week, This weekend, Next week, No Date), each with the resolved weekday on the right, then a month grid. | [Todoist date picker](https://mobbin.com/screens/6c83da1c-f6be-4326-b0d7-2ddcfa14ae5b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), also [ClickUp](https://mobbin.com/screens/7adaedae-0166-41aa-a924-8f183b5b468a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) and [Superlist](https://mobbin.com/screens/9cf9476f-7304-45d2-b810-838eb1b3f774?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | A popover with a text field (same parser), five presets (Today, Tomorrow, Next week, Next month, No date) and the system graphical `DatePicker`. |
| Typed date in a palette | Typing "next friday" shows the resolved date as one confirmable row. | [Featurebase](https://mobbin.com/screens/eda9dda2-c024-4f9c-9b2e-60d63ceb8673?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | The date chip spells out the resolved date, so the user sees what the phrase became before saving. |
| Status as a distinct glyph | Each status has its own circle glyph (empty, half-filled yellow, filled check). The list is grouped by status and the picker is a short menu. | [Linear status](https://mobbin.com/screens/d1d26f7d-e1e5-490f-ab4f-c96dd12854c1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | Three circle glyphs for the three statuses. |
| Status picker menu | A small menu listing To do, In progress, Done with a check on the current one. | [Height status menu](https://mobbin.com/screens/15f734f0-7a55-4fbf-9791-732bdca41869?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | A right-click menu with the three statuses. No search field in it. |
| Empty state | A headline, one sentence and one button ("Capture now, plan later"). A filtered-to-nothing list shows one quiet line. | [Todoist Inbox empty](https://mobbin.com/screens/fc60338b-3c2f-4081-8a92-18de8e754cc1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Todoist no matches](https://mobbin.com/screens/9b4bb3b4-1ab5-47be-ac99-886a0e78de55?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | `ContentUnavailableView` with an SF Symbol, one line and the hotkey. No illustration. |
| Launcher-style input | A single large search field with results under it, no window chrome. | [Raycast (iOS)](https://mobbin.com/screens/ff215a59-3e98-4365-a507-ab9f787fd082?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) | A field-first panel. Not from Mobbin: the Mac Raycast window and Things Quick Entry are centred, borderless and close on Esc; we copy that behaviour. |

### 8.2 Main window

`NavigationSplitView`: sidebar plus one list. No inspector column; editing happens inline and in a popover.

```
+----------------------+-------------------------------------------------+
|                      |  Today                                    [+]   |
|  Inbox           3   |  Thu 10 Dec                                     |
|                      |                                                 |
|  Today           4   |  IN PROGRESS                                    |
|  Upcoming       10   |  (◐) ENG-123 Fix login redirect     linear.app  |
|                      |                                                 |
|                      |  OVERDUE                          Reschedule    |
|                      |  ( ) Reply to landlord about renewal   2d late  |
|  ----------------    |                                                 |
|  Done                |  TODAY                                          |
|                      |  ( ) Send November invoice                      |
|                      |  ( ) Review launch checklist      basecamp.com  |
|                      |  (✓) ~~Book dentist~~                           |
|                      |                                                 |
|                      |  + New task                                     |
+----------------------+-------------------------------------------------+
```

The sketch above shows structure only. The look follows the Things 3 inspiration section: sentence-case section headers with a hairline, day headers as a bold day number plus the weekday, and grey metadata.

- Row: status circle, title, then right-aligned source host (grey, with a link glyph; clickable, opens the link popover, section 3.5; ⌘O opens the link) and due text. Due text appears only where the section header does not already say it. Overdue text is red with a small flag.
- Return or double-click opens the row in place as a card: the title becomes editable and one line of chips shows the task's status, date and link. The rest of the list dims. Cmd-Return closes it and keeps the changes; Esc closes it and reverts the title (a new task is discarded), and Cmd-Z brings the typed text back. There is no notes field and no separate detail pane. Clicking the date chip, or the due text on a closed row, opens the date popover; the link chip (always shown, "Add link" when empty) and the host label open the link popover (section 3.5).
- Keyboard. The full map, with scopes, lives in RESEARCH.md (Part 2, section 2) and is the source; this is the summary.
  - Views: Cmd-1 to Cmd-7 in sidebar order (Inbox, Today, Upcoming, Anytime, Done, All, Recently Deleted), Cmd-} and Cmd-{ for next and previous view, Cmd-0 shows the main window, Control-Cmd-S hides the sidebar, Cmd-F searches every task (section 8.2.1).
  - List: arrows (or J and K) move, Shift-arrows extend, Cmd-A selects all, Return opens the task as a card, Cmd-N adds a task and opens it.
  - Status: Space or Option-Cmd-3 toggles Done, Option-Cmd-2 toggles In progress, Option-Cmd-1 marks as Todo, S or Shift-Cmd-S opens the status popover (2026-12-14: Linear's keys; Cmd-K is now a second key for Search, and bare P is retired).
  - Go: G then I, E or X shows Inbox, All or Recently Deleted (Linear's). C adds a task, / searches, ? opens the shortcuts window, # recovers in Recently Deleted.
  - Dates: Cmd-D (or D, or Shift-D) opens the date popover, Cmd-T (or T) due today, Shift-Cmd-T due tomorrow, Shift-Cmd-D clears the date (moves to Anytime), Shift-Cmd-R reschedules overdue to today, Shift-Cmd-M moves to Anytime or back to the Inbox. Cmd-S is left unbound so Save is not redefined.
  - Other: Cmd-O (or O) opens the link, Cmd-L edits it, Cmd-C copies title and link, Option-Cmd-C copies the link, Delete or Cmd-Delete moves to Recently Deleted with no confirmation (in Recently Deleted: Cmd-Delete recovers, Delete or Option-Cmd-Delete deletes for good after a confirmation, Shift-Cmd-Delete empties it from any view), Cmd-Z and Shift-Cmd-Z undo and redo everything, Cmd-/ shows the keyboard shortcuts window.
  - Card: Cmd-Return (or Return) closes and keeps the changes, Cmd-Z reverts them. Esc discards a new task and reverts an edited title, with no confirmation; Cmd-Z after Esc brings the typed text back (decided 2026-12-10). Cmd-Delete in the title or note deletes to the start of the line, never the task (user report 2026-12-10); a task is deleted by keyboard only from the list. Single-letter keys are off while a card is open.
- The right-click menu on a row: Todo, In progress, Done (check on the current one), Set Date…, Add Link… or Edit Link… (one row), Move to Anytime or Move to Inbox (where it applies), Open Link, Delete. In Recently Deleted: Recover, Delete Immediately…. It shows no keyboard shortcuts, and Open Link is left out when the task has no link. Every item also exists in the menu bar (section 8.6).
- Completing a task: the check draws in (about 200 ms), the title fades to grey and is struck through, and the row stays where it is. With Reduce Motion on, the state changes without animation.

### 8.2.1 Search

One global search, in the system search field at the trailing end of the toolbar (below 520 pt of list width it is a magnifying-glass button that ⌘F or a click expands, as NSSearchToolbarItem does; the window is at least 660 pt wide, the list at least 440) (`NSSearchField` in a toolbar item: `.searchable` never passed ↓ or Esc to the app, DECISIONS M6). Research, the full key and focus tables and the implementation notes are in RESEARCH.md, Part 4; this is the summary.

- **Scope.** Every task, Done included, whatever view was showing. It is not a filter of the current view: the question is "where is that task?", and a filter makes you pick the view first. Since M4.5 every task has one home, so a result row can say exactly where it lives.
- **Matching.** The title, the link (the whole URL, so the host too) and the note. Every word typed must be found; case and accents are ignored; a word matches anywhere ("new" finds "renewal"). Dates are not matched ("fri" finds only titles containing "fri"). No operators, scopes, saved searches, recents or suggestions.
- **Results** replace the list as you type; the toolbar title reads "Search" with "4 results" under it, and no sidebar row is selected. Each task appears once: live tasks first with no header (by due date, undated last; a task completed today stays here, struck through), then a "Done" header and earlier completions, newest first. Every row says where it lives at the right: its due text ("2d late", "Today", "Sat", "Mon 4 Jan"), "Inbox" or "Anytime" for no date, the completion day under Done. The matched letters of the title or host are semibold.
- **Results are the ordinary list.** Return opens the card in place; Space, S, T, D, O and every Task command work on the selection (P until 1.1).
- **Keys.** Cmd-F focuses the field and selects its text. Down-arrow or Return moves to the first result. Esc, in the field or in the results, clears the search and returns to the view and row from before it. Cmd-1 to Cmd-4, the sidebar and Cmd-N also leave the search.
- **Empty field:** the current view is unchanged. **No results:** the system's `ContentUnavailableView.search`: "No Results for “dentsit”", "Check the spelling or try a new search."
- **VoiceOver.** The result count is announced when typing pauses; a row always reads its date.

### 8.3 Capture panel

About 640 points wide, centred horizontally in the upper third of the active screen.

```
        +------------------------------------------------------------+
        |  ENG-123 Fix login redirect|                               |
        |                                                            |
        |  [o Todo]  [ Fri 11 Dec  x ]  [ linear.app/…/ENG-123  x ]  |
        +------------------------------------------------------------+
```

The field starts with an empty status circle, so the panel reads as a task row being written (Things' Quick Entry does the same). Esc discards what was typed.

**Pills** (user request 2026-12-14, Linear's new-issue sheet; section 3.5): under the title, always shown in the row that held the chips (so the panel keeps its size): Status ("Todo" with its glyph), Date ("Add date" or the date), Link ("Add link" or the host). Empty ones are dim placeholders. A click opens the status, date or link popover on the draft; a typed date and a pasted link still fill them; a filled date or link keeps its x and ⌫ at the start of the title. Picking In progress saves the task started (it lands in Today). The link popover on a draft sets the link only; on an empty title it takes the host title and may fetch the page's, as a paste does. ⌃L opens the link pill's popover. The panel stays open while a pill's popover has the keys; a click elsewhere hides it as before.

Empty, with a link on the clipboard:

```
        +------------------------------------------------------------+
        |  New task                                                  |
        |                                                            |
        |  Link on clipboard: press Cmd-V                       Esc  |
        +------------------------------------------------------------+
```

### 8.4 Settings

One pane: Appearance (System, Light, Dark; also View > Appearance), hotkey recorder, launch at login, fetch link titles, show count on Dock icon (on by default: Today's sidebar count on the Dock icon, none at 0; DECISIONS 2026-12-15), alert me about tasks due today (off by default: one notification a day, the first time the Mac is opened; DECISIONS 2026-12-16).

### 8.3.1 Notes (M6)

One plain-text note per task (RESEARCH Part 5, option B). In the card it sits under the title; in the capture panel it is hidden until Tab. Tab or ↓ moves from the title to the note (↓ puts the cursor at its start), ⇧Tab or ↑ on the note's first line moves back (cursor at the end of the title), and with the title focused the footer says "↓ Note". Return in the note is a new line, ⌘↩ saves and ⇧⌘↩ saves and adds another. A row with a note shows a small grey glyph; search matches notes; undo covers note edits.

### 8.5 Human Interface Guidelines

The app follows the macOS HIG. In practice:

- **Structure.** A standard `NavigationSplitView` sidebar with a unified toolbar. The toolbar holds the view title and subtitle on the left and, on the right, New Task (plus, Cmd-N) and the system search field (Cmd-F, section 8.2.1). The canvas frames made before the search design draw a magnifying-glass button in its place; the SDK marks the behaviour that would give one (`SearchToolbarBehavior.minimize`) unavailable on macOS. The sidebar has the standard hide-sidebar button.
- **Controls.** Standard controls throughout: `List` rows, a context `Menu`, a `popover` with an arrow, `Form` with `.formStyle(.grouped)` and `Toggle` switches in Settings, and bordered or prominent push buttons. The Settings window has only its close button enabled.
- **Type.** The macOS text styles, never web sizes: Body 13 for task titles and sidebar items, Headline 13 semibold for section headers, Title 2 17 for day numbers, Subheadline 11 for metadata, counts and the toolbar subtitle, Footnote 10 for weekday initials, Title 1 22 for the capture field.
- **Colour.** Semantic colours in code, so light, dark and Increase Contrast are handled by the system, with two exceptions for contrast (decided 2026-12-10): the metadata grey (#5C5C61 light, #AEAEB2 dark; the system's secondary label colour is 3.9:1 on white) and the overdue red (#D92D20 light, #FF6B61 dark; `systemRed` is 3.6:1 on white) are code-defined dynamic colours, and under Increase Contrast they become `labelColor` and `systemRed`. Otherwise: `labelColor`, `secondaryLabelColor`, `tertiaryLabelColor` / `placeholderTextColor`, `separatorColor`, the app accent colour (indigo, from the asset catalog with light, dark and high-contrast variants), and `systemRed`, `systemOrange`, `systemGreen` for overdue, in progress and done. The hex values in section 9 are stand-ins for drawing mockups. State is never shown by colour alone: overdue has a flag and the word "late", statuses have distinct glyph shapes.
- **Liquid Glass.** Only where the system puts it: the sidebar, the toolbar group, menus, popovers and the capture panel. Task rows and the open card are plain content with no glass.
- **Symbols, spacing, focus.** SF Symbols only (section 11). 20 pt content margins (the list's selection is inset 20 pt from its edges, under the title), 32 pt rows in the list and 28 pt in the sidebar, 20 pt above a section header and 6 pt between it and its first row (user feedback 2026-12-10: "feels quite tight"), 8 pt between a glyph and its label. A draft (the open card, the ⌘N card, the capture panel) has one vertical rhythm, `DraftRhythm` (user feedback 2026-12-10: the card "feels tight"): in both cards 15 pt padding above the title and below the last row, 8 pt title to note, 12 pt note to chips, 10 pt chips to key hints; the panel, with its 22 pt title, keeps 16 pt title to note and 16 pt to the chips, and its own 22/18 pt padding. "+ New task" is an action, not a row: about 15 pt of white above it, 11 pt (subheadline) text and a small plus at the section headers' edge (not in the circle column), in a tertiary grey kept over 4.5:1 (#6E6E73 light, #8E8E93 dark). Text fields show the system focus ring; the list is reachable with full keyboard access.

### 8.6 Menu bar

Every command is in the menu bar, so nothing depends on a shortcut, the toolbar or a right-click. Items that do not apply are disabled, not hidden. From RESEARCH.md (Part 3, section 3).

| Menu | Items |
|---|---|
| Doot | About Doot · Settings… `⌘,`, Launch at Login, Fetch Link Titles, Show Count on Dock Icon, Alert About Tasks Due Today · Services · Hide Doot, Hide Others, Show All · Quit Doot |
| File | New Task `⌘N` · Open Task (Return, handled by the list), Close Task `⌘↩`, Open Link `⌘O` · Close Window `⌘W` |
| Edit | Undo, Redo · Cut, Copy, Paste, Delete `⌘⌫` (Recover in Recently Deleted), Delete Immediately… `⌥⌘⌫`, Empty Recently Deleted… `⇧⌘⌫`, Select All · Find > Search `⌘F` |
| View | Inbox, Today, Upcoming, Anytime, Done, All, Recently Deleted `⌘1`–`⌘7` · Next View `⌘}`, Previous View `⌘{` · Hide Sidebar `⌃⌘S` · Appearance > System, Light, Dark · Enter Full Screen `⌃⌘F` |
| Task | Status… `⇧⌘S`, Mark as Todo `⌥⌘1`, Mark as In Progress `⌥⌘2`, Mark as Done `⌥⌘3` · Set Date… `⌘D`, Plan for Today `⌘T` (a toggle; 1.1), Due Tomorrow `⇧⌘T`, Clear Date `⇧⌘D` · Edit Link… `⌘L` · Move to Anytime / Move to Inbox `⇧⌘M` · Reschedule Overdue `⇧⌘R` |
| Window | Minimize, Zoom · Main Window `⌘0` · Bring All to Front |
| Help | Keyboard Shortcuts `⌘/` (no help book): one grid, keys right-aligned in a 150 pt column, 16 pt gap, then the descriptions; each group header sits at the descriptions' left edge, 16 pt above it (none above the first) and 8 pt below |

No Format menu: Doot has no formatted text. Undo and Redo name the action ("Undo Delete Task"). Window tabbing is off so `⌘T` is not "New Tab".

## Things 3 inspiration

Things 3 (Cultured Code) is the reference for how Doot should feel. This section records what makes it special, what Doot takes from it, and what it leaves out. The scope of the plan does not change: Inbox, Today and Upcoming, three statuses, date-only deadlines, paste capture and the hotkey panel.

**Sources and their limits.** Mobbin has Things 3 for iPhone only: [Today with This Evening](https://mobbin.com/screens/feadd020-045b-477e-b54f-d4c405995a58?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [a to-do open as a card](https://mobbin.com/screens/18b05379-2af1-41ab-afef-0ca4870933c1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [the tutorial to-do card](https://mobbin.com/screens/fd763141-17b8-4879-91ba-0cf983a4c434?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [the When picker](https://mobbin.com/screens/79b21b78-f56c-4d87-8b89-466ee2ef180c?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [a project with headings](https://mobbin.com/screens/ff5ef47a-ab1f-4138-812c-f0169388180c?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). Mac behaviour comes from Cultured Code's [features page](https://culturedcode.com/things/features/), its [Mac keyboard shortcuts](https://culturedcode.com/things/support/articles/2785159/) and [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) articles, and the [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/). No Apple Design Award write-up was found, only the fact that the iPhone app won in 2017. No source found describes the completion animation, the Mac Upcoming list's day headers or the sidebar grouping; those three rows are from general knowledge and are marked.

**What makes it special, in one paragraph.** The page is mostly empty. MacStories describes it as "dominated by white space, but it uses bold fonts, lovely icons, and thoughtful splashes of color". A row is a checkbox and a title; everything else appears only when the task has it. Opening a to-do does not navigate anywhere: the row "smoothly transforms into a clear white piece of paper" while the list fades behind it. Dates are typed, not picked ("Tom", "in fou"). Every action has a key. And the feature list is short on purpose.

### Adopted: feel and polish, no new features

| Quality | What Things does | What Doot does |
|---|---|---|
| Whitespace and bold type | Large bold list title with its icon, generous row spacing, no row separators. | No row separators and nothing in a row that the task does not have. Section headers are 13 pt semibold in sentence case with a hairline running to the right, replacing the small uppercase labels. The large in-content title and the 36 pt rows lost to the HIG (see below). |
| Day headers | Upcoming shows a large day number with the weekday beside it (general knowledge, not in the sources). | The Done view uses a 17 pt bold day number plus the weekday ("10 Today · Thursday", "9 Wednesday"); Upcoming has one level of range headers and the date on each row (M4.5). |
| Calm colour | Colour is a signal: the yellow star for Today, a red flag for a deadline. Titles and metadata are black and grey. | Rows are monochrome. The source host is grey with a link glyph, not indigo. Indigo is kept for selection, today and the two buttons. Red means overdue only. Amber and green appear only inside the status glyph. |
| Restraint in a row | Small glyphs appear only when a to-do has a note, checklist or deadline. | A row shows the host only if it has a link and due text only if the header does not already say it. No empty placeholders. |
| Open in place as a card | The row expands into a white card; the rest of the list fades; fields sit in one quiet line at the bottom. | Return or double-click opens the row as a card with the title and three chips: status, date, link. This replaces in-place title editing. It shows existing fields only; no notes. |
| Completion | The checkbox fills, the title greys, and the row lingers briefly before leaving (general knowledge). | The check draws in over about 200 ms, the title fades and is struck through, and the row stays until the end of the day, as section 3.4 already says. Honours Reduce Motion. |
| Typed dates | Jump Start: Cmd-S opens the When popover and you type "Tom" or "in four days". | Same parser as capture. Shift-Cmd-D opens the date popover with the text field focused; the resolved date is spelled out beside what you type. |
| Keyboard first | Cmd-N new, Return open, Cmd-Return close, Cmd-K complete, Cmd-S When, Cmd-T Today, Cmd-1 to Cmd-6 lists. | The same keys wherever Doot has the same idea (section 8.2), except Set Date, which is Shift-Cmd-D because the HIG reserves Cmd-S for Save. Space and P stay as the quick status keys. |
| Quick Entry feel | Ctrl-Space opens a small to-do-shaped window over any app. Esc discards. | The capture panel starts with a status circle so it looks like a row being written. Enter saves, because there is only one line; Esc discards. |
| Sidebar grouping | Lists are grouped by space, not lines (general knowledge). | Inbox; Today and Upcoming; Done: three groups separated by a gap. No divider line. |
| Plain names | "Today" and "This Evening" are named for how you think about the day, not for a filter. | Headers read "In progress", "Overdue", "Today". No jargon such as "Due" or "Backlog". |

### Skipped on purpose

| Things feature | Why Doot leaves it out |
|---|---|
| Projects and Areas | Doot sorts by time only; the source link already says where a task came from. |
| Headings | They exist to structure projects, which Doot does not have. |
| Tags | A second way to organise needs filters and a manager; Cmd-F on the title is enough. |
| Checklists | Sub-steps live in the linked Linear or Basecamp item. |
| Notes | The link is the note. A notes field would turn the card into an editor. |
| Repeating to-dos | Needs recurrence rules and catch-up logic; out of scope for v1. |
| Reminders and times | Deadlines are date only by decision. One optional alert a day names the tasks due today (1.1, DECISIONS 2026-12-16). |
| This Evening | It splits a day by time, which date-only deadlines cannot express. Doot's "In progress" section does the comparable job of showing what you are on now. |
| Start date separate from deadline | One date per task keeps every task in one home: Inbox, Today or Upcoming. |
| Someday | Anytime holds sorted undated tasks (1.1); there is no separate Someday. (Anytime was skipped until 1.1, when the Inbox became the unsorted tasks only.) |
| Logbook | The Done view is the same idea, minus cancelled items. Deleted tasks go to Recently Deleted (added 2026-12-10, user request), kept apart from Done. |
| Magic Plus drag | It is a touch gesture for placing items in projects and headings. Doot has a plus button, Cmd-N and the hotkey. |
| Calendar events in Today | Needs calendar permission and a second data source. |
| Quick Entry with Autofill | It reads the frontmost app through a helper; capture is paste only by decision. |
| Type Travel and Quick Find | Four views fit on Cmd-1 to Cmd-4. Search is the toolbar field on Cmd-F (section 8.2.1), not a popover opened by typing: bare letters are list commands. |
| Mini month grid | Tried, removed for simplicity. |
| Manual reordering | Built in 1.1 (user decision 2026-12-14): drag within a section, ⌥⌘↑ ⌥⌘↓; among the tasks with the same due day (section 3.4). |

Notes: re-examined in RESEARCH Part 5 (a single plain-text note, proposed as a scope add). Pending user decision; until then the Notes row in the table above stands.

### Where Things-style polish gave way to the HIG

The design follows Apple's macOS Human Interface Guidelines (section 8.5). Where the two pulled apart, the HIG won:

| Things-style choice | HIG choice used instead |
|---|---|
| Large bold title with an icon inside the content | Window title and subtitle in the unified toolbar ("Today" / "Thu 10 Dec"), set with `navigationTitle` and `navigationSubtitle`. |
| Airy 36 pt rows with 14 pt titles | 32 pt rows with 13 pt body text: a little looser than the standard 28 pt list (user feedback 2026-12-10), still the system's text sizes. |
| 20 pt day numbers | 17 pt (Title 2). |
| Soft tinted row selection | The standard list selection: accent fill with white text while the list has focus. |
| Things' custom dark When sheet | A standard popover with an arrow, a text field with the system focus ring, and the system graphical date picker. |
| A floating round plus button | Toolbar items: New Task and the system search field. |
| Cmd-S for the date popover | Shift-Cmd-D, then Cmd-D since 2026-12-14 (Linear's keys). Cmd-S means Save on the Mac and is left unbound. |

Two Things-style choices are kept and flagged for the HIG audit in RESEARCH.md. The status control is a circle, not the square macOS checkbox, because it has three states; it uses the SF Symbols `circle` family as Reminders does. The open-in-place card is a custom content view; it is built from a standard text field and buttons and uses no glass.

## 9. Mockup brief (for Canva)

This section is written to be turned straight into Canva designs. Twelve frames, plus one optional dark frame, plus frame 14 (a task open as a card), plus frames 15 and 16 (search). The mockups now live on a Claude Design canvas, which also holds a status-menu frame and a link-resolving capture frame.

### 9.1 Shared specifications

**Canvas.** 1440 x 900 px per frame. Frames 1 to 9 and 12 show one app window, 1100 x 700 px, centred, corner radius 16, with a soft shadow (0 y-offset 20, blur 60, black at 20%), on a plain backdrop #E9E9EE. Frames 10 and 11 show the capture panel over a blurred, dimmed screenshot of any other app (or a flat #C9CBD3 backdrop).

**"Today" in every frame is Thursday 10 December 2026.** The week runs Monday 7 to Sunday 13 December.

**Colours (light appearance)**

| Role | Hex |
|---|---|
| Window content background | #FFFFFF |
| Sidebar background | #F3F3F6 (if Canva allows, 85% opacity over a faint blur, to suggest glass) |
| Primary text | #1D1D1F |
| Secondary text | #5C5C61 |
| Tertiary text and placeholders | #707075 (4.9:1 on white; the earlier #A1A1A6 failed 4.5:1) |
| Hairlines and separators | #E5E5EA |
| Accent (selection, today, primary button) | #5B5BD6 indigo |
| Selected sidebar row fill | #E6E6FA |
| In progress | #E5A000 amber |
| Done | #2FA45F green |
| Overdue | #D92D20 red |
| Chip fill / chip text | #F0F0F4 / #1D1D1F |
| Panel background | #FFFFFF at 80% over blur, 1 px border #FFFFFF at 60% |

Dark appearance (optional frame 13 only): content #1E1E20, sidebar #29292C, primary text #F5F5F7, secondary #AEAEB2, tertiary #8E8E93, hairlines #3A3A3C, accent #7C7CF0, selected row #34345A. Status colours unchanged, except overdue red, which is #FF6B61 on dark for contrast.

**Typography.** The real app uses the system font, SF Pro. In Canva use SF Pro if it is uploaded, otherwise Inter.

| Element | Size / weight | Colour |
|---|---|---|
| View title ("Today"), in the toolbar | 15 bold | Primary |
| View subtitle ("Thu 10 Dec"), under it in the toolbar | 11 regular | Secondary |
| Section header ("Overdue") | 13 semibold, sentence case, followed by a hairline that runs to the right edge | Primary (red for Overdue) |
| Day header ("14 Monday") | 17 bold day number, then the weekday in 11 semibold, then the same hairline | Number Primary, weekday Secondary; both red on an overdue day |
| Task title | 13 regular | Primary; done tasks Tertiary with strikethrough |
| Row metadata (host, due text) | 11 regular | Secondary, host with an 11 px link glyph; overdue text red with an 11 px flag |
| Sidebar item | 13 regular, icon in accent | Primary |
| Sidebar count | 11 regular | Secondary |
| Capture field | 22 regular | Primary; placeholder Tertiary |
| Chip text | 12 medium | Primary |
| Key hints ("Enter", "Esc") | 11 medium in a rounded outline, radius 5 | Secondary |

**Status glyphs** (16 px, left of each title): Todo = empty circle, 1.5 px stroke #8E8E93. In progress = circle with the left half filled, amber. Done = filled green circle with a white checkmark. The glyph is 16 px but its click area is at least 20 x 20 pt; the same minimum applies to the "x" on a chip.

**Window layout.** Sidebar 220 px wide, full height, with the three window buttons (red #FF5F57, yellow #FEBC2E, green #28C840, 12 px) at top left, 20 px from the edges. A hide-sidebar button sits at the sidebar's top right. Sidebar items start 56 px from the top, each row 28 px high with a 16 px icon in accent, 8 px left padding, radius 6 on the selected row. A 14 px gap, with no line, separates Inbox; Today and Upcoming; Done (the five time views until M4.5). Content area: a 52 px unified toolbar with the title and subtitle at the left (20 px in) and, at the right, one glass capsule (36 px high) holding a magnifying-glass button and a plus button. Below it, 20 px left and right padding. Task rows are 28 px high with no separators between rows; a selected row is filled with the accent and its text is white. Section headers have 18 px above and 4 px below; day headers 16 px above and 4 px below. Wherever a frame below gives a header in capitals ("IN PROGRESS", "FRI 11 DEC"), set it in the new style ("In progress", "11 Friday"). The last line of every list is "+ New task" in Tertiary, set apart as an action (section 8.5: gap above, 11 pt, plus at the header edge).

**Sidebar copy in every main-window frame** (icon, label, count): tray "Inbox" 3 · (gap) · sun "Today" 4 · calendar "Upcoming" 10 · (gap) · check-circle "Done" (no count), since M4.5 (the canvas Q19 frames; the M2 brief had the four range rows). The selected row changes per frame.

### 9.2 Frames

**Frame 1. Today** (sidebar: Today selected)
Title "Today", subtitle "Thu 10 Dec".
- Section "IN PROGRESS": (in progress) "ENG-123 Fix login redirect" · right: "linear.app"
- Section "OVERDUE", with a right-aligned text button "Reschedule" in accent: (todo) "Reply to landlord about renewal" · right: "2d late" in red
- Section "TODAY": (todo) "Send November invoice" · (todo) "Review launch checklist" · right: "basecamp.com" · (done) "Book dentist"
- "+ New task"

Frames 2 to 5 (the M2 range views) were cut in M4.5; the canvas frames "Proposal (Q19): Upcoming, one list" and "Proposal (Q19): Today, one home per task" are the reference (section 3.4).

**Frame 6. Inbox** (Inbox selected)
Title "Inbox", subtitle "No date yet" ("Not sorted yet" since 1.1, section 3.4). No section headers.
- (todo) "owner/repo#42 Crash on launch" · "github.com"
- (todo) "Idea: weekly review checklist"
- (todo) "Call the bank"
- "+ New task"

**Frame 7. Done** (Done selected)
Title "Done", subtitle "3 completed". All rows use the done glyph and struck-through Tertiary titles.
- "TODAY · THU 10 DEC": "Book dentist"
- "WED 9 DEC": "Order new keyboard"
- "MON 7 DEC": "Update résumé"

**Frame 8. Empty state** (Today selected, sidebar counts all blank)
Content area empty except a centred block: a 48 px sun icon in Tertiary; headline "Nothing due today" (17 semibold, Primary); line "Press ⌥Space anywhere to add a task." (the capture hotkey as set) (13, Secondary); a standard prominent button "New Task" (accent fill, white text, radius 6). Optional variant for Inbox: tray icon, "Inbox is empty", "Tasks without a date land here."

**Frame 9. Date popover** (frame 1 with a popover open under the "Send November invoice" row)
A standard popover with an arrow pointing at the row, 260 px wide, radius 12, shadow. The text field shows the focus ring. Top: a text field with the typed text "next fri" and, right-aligned in Secondary, "Fri 18 Dec". Then five rows with a right-aligned weekday in Secondary: "Today  Thu" · "Tomorrow  Fri" · "Next week  Mon 14" · "Next month  Fri 1 Jan" · "No date". Then a month grid for December 2026 with 10 circled in accent.

**Frame 10. Capture panel, empty**
Panel 640 x 112 px, radius 24 (as on the canvas and in the app; was 20), centred horizontally, top edge 220 px from the top of the canvas, panel background as specified, shadow (0, 24, blur 80, black 30%).
- Line 1, 24 px from top and left: an empty 20 px status circle, then the placeholder "New task" (22, Tertiary), with a thin accent text cursor before it.
- Line 2, 20 px from the bottom: left, a link icon and "Link on clipboard: press ⌘V" (12, Secondary).
- Footer, below a hairline, right-aligned (11, Secondary), each with its key in a rounded outline: "↩ Save" · "⇧↩ Save and add another" · "Esc Discard". The panel is about 144 px tall with the footer.

**Frame 11. Capture panel, filled**
Same panel.
- Line 1: the status circle, then "ENG-123 Fix login redirect" (22, Primary) with the cursor at the end.
- Line 2: left, two chips (height 24, radius 12, chip fill): calendar icon "Fri 11 Dec" x · link icon "linear.app/…/ENG-123" x.
- The same footer as frame 10.
- Optional caption under the panel, outside it, for presentation only: "Typed: ⌘V, then “fri”".

**Frame 12. Settings**
A small window, 480 x 260 px, centred, title bar text "Doot Settings". Only the close button is coloured; the other two window buttons are grey. Three rows in one grouped box, label left (13, Primary), control right, 36 px per row, hairlines between:
- "Capture shortcut" · a recorder field showing "⌃ ⌥ Space" with a small x to clear
- "Launch at login" · switch, off
- "Fetch link titles" · switch, on (accent) · beneath it in 11 Secondary: "Titles are fetched directly from the link's site. Turn off to keep Doot fully offline."

**Optional frame 13. Today, dark appearance.** Frame 1 recoloured with the dark palette.

**Frame 14. Task open as a card** (frame 1 with "Review launch checklist" open)
The row becomes a white card, radius 10, 12 px wider than the list on each side, shadow (0, 10, blur 30, black 16%). Line 1: status circle and the title (13 regular) with a text cursor. Line 2, the note ("Notes" placeholder), 8 pt under the title row; line 3, 12 pt under it and indented to the title: three chips (chip fill, 12 medium): circle "Todo" · calendar "Today" · link "3.basecamp.com/…/todos/789"; right, key hint "⌘↩". 15 pt padding above the title and below the chips. Every other row and header is at 40% opacity.

**Frame 15. Search, with results** (no sidebar row selected)
Title "Search", subtitle "4 results". The toolbar's right side is not the capsule of the other frames: a round glass button (36 px) with the plus, then the system search field, a glass capsule 240 x 36 px with a 14 px magnifying glass in Secondary, the typed text "new" (13 regular, Primary), a grey clear button at its right end, and the focus ring (accent at 45%, 3.5 px) because the field has focus. In each title the letters that match, "new", are heavier: semibold in the app, drawn at weight 700 on the canvas so it shows at 13 px, and in Secondary on the Done row.
- No header: (todo) "Reply to landlord about renewal" · right: link glyph "Mail" · "2d late" in red with the flag. This row is selected while focus is in the field, so its fill is grey #E4E4E9 and its text stays Primary. · (todo) "Renew car insurance" · right: "Sat" · (todo) "Renew domain name" · right: "Mon 4 Jan"
- Section "Done": (done) "Order new keyboard" · right: "Wed 9 Dec"
- No "+ New task" row.

**Frame 16. Search, no results** (no sidebar row selected)
Title "Search", subtitle "No results". The same toolbar with "dentsit" in the field. Content area empty except a centred block, laid out as in frame 8: a 48 px magnifying glass in Tertiary; headline "No Results for “dentsit”" (17 semibold, Primary); line "Check the spelling or try a new search." (13, Secondary). No button.

## 10. Tech stack

| Choice | Why |
|---|---|
| Minimum macOS 27.0, macOS 27 SDK, Xcode 27 | The user wants the latest stack and does not need older systems; one OS version to build and test against, with the current SwiftData fixes. Liquid Glass (introduced in 26) is the default look. |
| Swift 6.4, Swift 6 language mode, main-actor default isolation | Strict concurrency from the start is cheaper than turning it on later; the app is almost entirely UI code. |
| SwiftUI for all views | Least code for a list app, and the standard controls carry the current design. |
| AppKit only for the `NSPanel` | SwiftUI has no non-activating floating panel. |
| SwiftData | One model, a local store, and `@Query` drives the lists. Core Data or GRDB would be more code for no gain at this size. The macOS 27 sectioned queries may replace manual day grouping (**verify** in M2; grouping in memory is the fallback). |
| Observation (`@Observable`) | For the small amount of app state. No Combine, no `ObservableObject`. |
| `KeyboardShortcuts` 3.1.0 via SwiftPM | The only dependency. Sandbox-safe hotkey plus a recorder control. |
| `LinkPresentation` | Native title fetch. |
| `NSDataDetector` plus a three-phrase pre-pass | Date parsing with no dependency (tested, section 6). |
| `SMAppService` | Launch at login without a helper app. |
| Swift Testing | Tests for the parser, the title rules and the date ranges. |
| App Intents | Not in v1, because capture is paste-only by decision. It is the first thing to add if Shortcuts or Spotlight support is wanted. |
| No iCloud | Local only, as required. CloudKit sync through SwiftData is a possible later option and would be opt-in. |

## 11. Icons

**App icon.** Built in Icon Composer as a layered `.icon` file: a background layer plus one or two foreground glyph layers supplied as SVG, with glass, specular and shadow settings per layer. Check the default, dark, clear and tinted renderings. Xcode builds the fallback sizes.

Chosen: concept 1, the two glass beads. The master is `design/icon.svg`, and the canvas has an "App icon" frame showing it at 1024, 256, 128, 64 and 32 px in the default, dark, clear and tinted appearances. Concepts 2 and 3 are kept as history.

1. **The two o's.** The "oo" of Doot as two plain round glass beads side by side, the right one sitting slightly lower, as if it has just been pressed. Indigo on a pale background. Reads at 16 px as two dots. Recommended: it is the name as a picture and the beads take the glass effect well. No checkmark, because the HIG rules out replicas of interface elements and SF Symbols in an app icon. Since 2026-12-11 the left bead is half full (lower half solid, upper half pale), the right one solid; see DECISIONS.
2. **The toot.** A small rounded horn, seen from the side, with a single sound arc leaving its bell. The most playful, and it is the name as a sound. Risk: at small sizes it can read as a speaker or volume icon.
3. **d with a tick.** A heavy lowercase d with one chunky, custom-drawn tick cut out of its bowl as a single filled shape (not the SF Symbol checkmark, and not the app's Done glyph). Most distinctive as a letter mark, least playful.

**Building it.** The shipped `Doot.icon` is written as files (2026-12-11, [ICON.md](ICON.md)); the steps below are the original Icon Composer recipe. The master SVG is flat on purpose: a 1024 canvas, the 824 x 824 icon shape inset 100 with corner radius 186, and two circles of radius 152, now centred at (328, 496) and (696, 536).

1. Export the two groups `bead-left` and `bead-right` from `design/icon.svg` as separate SVG files, each on the full 1024 canvas so they keep their position. Do not export the `background` group; it is there only so the master previews correctly.
2. In Icon Composer, create a new icon and set the background fill to a vertical gradient from #FBFBFF to #E4E4F3. Set the dark background to #2C2C3A to #15151C.
3. Add the two bead files as two layers in one group, right bead above left. Fill #5B5BD6; in the dark appearance use #7C7CF0.
4. On the group, turn Liquid Glass on, with specular highlights on, a small blur, translucency low (the beads should stay solid indigo), and a neutral shadow.
5. Leave the clear and tinted (mono) appearances to the system; check that the two beads stay distinct in each. If they merge at 32 px, move the centres 8 px further apart.
6. Check all six renderings (default, dark, clear light, clear dark, tinted light, tinted dark) at 1024, 128 and 32 px, then save as `Doot.icon` and add it to the Xcode target.

Colour: indigo (#5B5BD6) as the single brand and accent colour, on a neutral background. Amber, green and red stay reserved for status.

**Menu bar icon.** Not needed: the app has no menu bar item. If one is ever added it should be a monochrome template image (alpha only, 16 to 18 points, PDF or SVG) of the two-circles outline.

**In-app icons (SF Symbols; all names confirmed to resolve on this Mac).**

| Use | Symbol |
|---|---|
| Todo | `circle` |
| In progress | `circle.lefthalf.filled` |
| Done | `checkmark.circle.fill` |
| Inbox | `tray` |
| Today | `sun.max` |
| Upcoming | `calendar` |
| Done view | `checkmark.circle` |
| Link chip | `link`, or the service's mark for GitHub, Basecamp, Google Docs, Sheets and Slides, Linear and Slack (1.1, section 5) |
| Date chip | `calendar.badge.clock` |
| Overdue | `exclamationmark.circle` |
| New task | `plus` |

## 12. App Store readiness

Nothing here blocks personal use, but each item is cheaper to do from the start.

**Entitlements by feature**

| Feature | Entitlement |
|---|---|
| Everything | `com.apple.security.app-sandbox` |
| Link title fetch | `com.apple.security.network.client` |
| Global hotkey | None |
| Paste and the clipboard hint | None |
| Launch at login | None |
| Share Extension, if added later | `com.apple.security.application-groups` on app and extension |

Not requested, deliberately: Apple Events automation, Accessibility, Input Monitoring, any file access, incoming network.

**"Local only" and the network entitlement.** The app has outgoing network access for one purpose: fetching the title of a link the user pasted, straight from that link's host. No data goes to the developer. Say this plainly in the App Store description and review notes. The feature has an off switch.

**Checklist**

- [ ] Bundle ID `dev.amree.doot.mac`, team `X39HY3TPLT`, automatic signing. Leave room for `dev.amree.doot.mac.share` and `group.dev.amree.doot` if an extension is added.
- [ ] Hardened Runtime enabled with no runtime exceptions. Required for notarised direct distribution and harmless for the store.
- [ ] `PrivacyInfo.xcprivacy`: tracking false, no tracking domains, no collected data types, a required-reason entry for UserDefaults (`CA92.1`). Check whether `KeyboardShortcuts` ships its own manifest.
- [ ] Privacy label in App Store Connect: "Data Not Collected".
- [ ] `ITSAppUsesNonExemptEncryption = NO` (HTTPS only).
- [ ] Reserve the app name; fill in `docs/appstore/LISTING.md` (template below).
- [ ] Screenshots: five at 2880x1800, built with `make store-shots` from `docs/appstore/shots.html` (below). Planned set: capture panel over another app, Today with overdue, Upcoming, the date popover, Settings.
- [ ] Review notes and a screen recording, prepared before the first submission (below).
- [ ] App icon as an Icon Composer `.icon` file.
- [ ] A TestFlight for Mac build before submission.

**Rejection risks**

| Risk | Status |
|---|---|
| Accessibility API to read selected text in other apps | Not used, by decision. It does not work in the sandbox and is a common rejection. |
| Apple Events to script Mail or browsers | Not used. Needs a temporary-exception entitlement that review usually refuses. |
| Launch at login without consent | It is an off-by-default toggle. |
| Reading the clipboard without user action | Only the detect API runs when the panel opens; content is read on paste. |
| App keeps running with no window | It is a Dock app with a running indicator; Cmd-Q and the Dock menu quit it. |
| Other companies' names and logos in metadata or screenshots | Describe sources generically ("issue trackers, chat, mail"). Before publishing screenshots, replace "linear.app", "basecamp.com" and "slack.com" in the mockup copy with neutral hosts. |
| Name already taken | Reserve early; have a suffix ready. |
| 2.1 Information Needed | WorkedEnough got this on its first submission and a screen recording answered it. Doot submits the notes and the recording up front. |
| Minimum functionality (guideline 4.2) | Low risk: hotkey capture, link titles and date parsing are real features. |

### 12.1 Conventions carried over from WorkedEnough

WorkedEnough (`/Users/amree/Workspaces/Personal/workedenough`) is the same developer's Mac app, live on the Mac App Store since 2026-12-01. Doot uses its release process. The sources are its `docs/RELEASE.md` (Playbook), `docs/appstore/LISTING.md`, `docs/SITE.md`, `Makefile` and `scripts/asc`.

**Decided**

- Free, all territories. No purchases, no paywall. Primary category Productivity.
- Site at https://doot.amree.dev: a Cloudflare Worker serving static files from `web/` (`wrangler.jsonc`, `make site`), with no build step and no JavaScript. Privacy at `/privacy`, support at `/support`. Support mail is `support@amree.dev`, the address WorkedEnough uses.
- No analytics, crash reporting or auto-updater, in the app or on the site.

**Listing template** (`docs/appstore/LISTING.md`, the source of truth for store text; Apple's limits in brackets)

| Field | Value |
|---|---|
| Name [30] | Doot (or "Doot: Quick Todo" if the name is taken) |
| Subtitle [30] | To be written |
| Primary category | Productivity |
| Privacy Policy URL | https://doot.amree.dev/privacy |
| Support URL | https://doot.amree.dev/support |
| Marketing URL | https://doot.amree.dev |
| Copyright | 2026 Amree Zaid |
| Price | Free (all territories) |
| App Privacy | Data Not Collected |
| Age rating | 4+ (None or No to every question) |
| Export compliance | `ITSAppUsesNonExemptEncryption = NO` in Info.plist |
| Sign-in required | No |
| Review contact | support@amree.dev |

The file also holds the promotional text [170], keywords [100], description [4000] and What's New, as WorkedEnough's does.

**Review notes and recording.** Copy the section headings from WorkedEnough's LISTING.md, which are the ones Apple asked for: Screen recording, Purpose and audience, How to use it, External services, Regional differences, Regulated industry / third-party material. Record the screen from app launch: press the hotkey over another app, paste a link, type "fri", save, then show the task in the main window. Keep the notes on every submission.

**First submission, in order**

1. Register the bundle ID and create the app record in App Store Connect (done in M0, when the name is reserved). Put the App Apple ID in `docs/RELEASE.md`. The agreements, banking and tax forms are account-wide and already active.
2. Site: write `web/` and run `make site`. The first deploy adds a DNS record, so a person runs it. Check that `/`, `/privacy` and `/support` return 200 before giving Apple the URLs.
3. `make upload`, then smoke-test the build on TestFlight for macOS.
4. Push the price, age rating, categories, listing text, screenshots, review contact and notes with `scripts/asc`.
5. Set App Privacy to "Data Not Collected" in the web form. The API cannot set it.
6. Attach the build and the recording, then Submit for Review. This is a human click; agents stop before it.
7. After approval, replace the site's "Coming soon" buttons with the App Store link.

**Shipping an update** (WorkedEnough `docs/RELEASE.md`, Playbook; copy it into Doot's `docs/RELEASE.md`)

1. Bump `CFBundleShortVersionString` in Info.plist and commit first. The build number is `git rev-list --count HEAD`, and App Store Connect rejects one it has already seen.
2. `make upload`: regenerates the project, archives, exports a signed `.pkg` and uploads it. It first strips `com.apple.quarantine` from the sources. A quarantined file fails processing with ITMS-91109, which arrives by email only; the build never appears.
3. Poll `scripts/asc GET '/v1/builds?filter%5Bapp%5D=<App Apple ID>'` until `processingState` is `VALID` (5 to 15 minutes).
4. Create the version through the API: `POST /v1/appStoreVersions` (`platform: MAC_OS`), `PATCH` the en-GB localisation with `whatsNew` (required on every update), then `PATCH` the build relationship.
5. Screenshots only if the UI changed.
6. Submit for Review by hand.

**Credentials.** Signing uses the Apple ID signed in to Xcode, with `-allowProvisioningUpdates`; no certificate or profile is in the repo. Upload and API calls use the existing App Store Connect team key (role App Manager): the `.p8` in `~/.appstoreconnect/private_keys/`, the Key ID and Issuer ID in a 1Password item named only in the untracked `.env.local`. It is a team key, so Doot needs no new one. Individual keys cannot upload.

**What does not carry over**

| WorkedEnough | Doot |
|---|---|
| "No network connections" in the description, the privacy page and the review notes ("External services: None"). | Doot has `network.client` for link titles. All three must say that a title is fetched from the pasted link's own host, that nothing goes to the developer, and that a switch turns it off. The privacy label stays "Data Not Collected". |
| `files.user-selected.read-write` entitlement, for export. | Not requested. Doot has no file export. |
| `LSUIElement`, and "app does not launch" as the top rejection risk. | Doot is a Dock app with a window. Its notes lead with the hotkey and with the app staying open after the window closes. |
| Store screenshots composed from `make snapshots` renders. | The offscreen renderer cannot draw Liquid Glass (WorkedEnough DECISIONS 2026-11-12; RELEASE.md, "Pending for 1.0.1"). Doot's sidebar, toolbar and panel are glass, so `docs/appstore/src/` holds real window captures (`screencapture -w`) of a demo store. `make store-shots` is unchanged. |
| Secondary category Business. | None chosen. |

**Reused as is.** Each line names the WorkedEnough file to read before doing the work.

- Security pass before release: `docs/DECISIONS.md`, 2026-11-12 "Release security pass". Check the entitlements of the shipped binary, that debug-only flags are compiled out of release builds, the site headers in `web/_headers` (HSTS, a CSP with `script-src 'none'`), and that git history holds no keys.
- Quarantine attribute (ITMS-91109): `Makefile`, `archive` target.
- Build number and About panel: `docs/DECISIONS.md`, 2026-11-12 "About panel, and the build number is the commit count". Doot uses the standard About panel too.
- Signing and key roles: `docs/DECISIONS.md`, 2026-11-12 "Signing through the Xcode account".
- Liquid Glass: `docs/DECISIONS.md`, 2026-11-12, both "macOS 26" entries. Glass is for controls that float above content, never glass on glass. A fixed frame inside a glass button only adds padding. Toolbar items are icon-only, so give each a `Label` with a title and an icon, or it draws an empty pill.
- Translucent panels: `docs/DECISIONS.md`, 2026-11-11 "The popover is opaque". A vibrant panel over a dark desktop looked faded when the app forced Light appearance. Doot has no appearance setting; check the capture panel if one is added.
- Settings layout: `docs/DECISIONS.md`, 2026-11-12 (values right-aligned as in System Settings, width 420) and 2026-08-03 "Settings shows only what can be changed" (no read-only rows; no panes until the window would scroll).
- Type sizes: `docs/DECISIONS.md`, 2026-08-03 "Nothing that is content or a control sits at the 10pt floor". Section 8.5 uses 10 pt for weekday initials only.
- Colour is never the only signal: `docs/DECISIONS.md`, 2026-11-11 "Negative balances". Section 8.5 already follows it.
- Hotkey and launch at login: `docs/DECISIONS.md`, 2026-07-31. It records a Carbon hotkey as sandbox-safe, but the current WorkedEnough source has no hotkey, so the M3 check in section 7 still stands. `SMAppService` needs the real `.app`, so test launch at login with `make install`, not `make run`.
- Concurrency traps: `README.md`, "Invariants". `NSAlert.runModal` from a `Task` hangs the main thread, and a polling loop must exit when cancelled.
- Site: `docs/SITE.md`. Register the extensionless URLs with Apple.
- Agent limits: `docs/RELEASE.md`, "Agent permissions". An agent does not make DNS or mail-routing changes; a person runs the first `make site`.

## 13. Milestones

Each step leaves a working app. Estimates are focused working time for one developer. The canvas mockups are done and not counted.

| # | Step | Result | Estimate |
|---|---|---|---|
| 0 | Project setup, mirroring WorkedEnough (section 13.1): repo layout, Makefile, `project.yml`, `DootCore` package, docs files, sandbox and hardened runtime on, Swift 6 mode, bundle ID `dev.amree.doot.mac`, git, placeholder icon, reserve the App Store name. | An empty sandboxed app launches from `make install`; `make test` passes. | 1 day |
| 1 | `TodoItem` model, Inbox list, add inline, edit title, toggle Done, delete with Undo. | A usable plain todo list. | 1 day |
| 2 | Three statuses, due date, date popover with presets, sidebar with the five time views plus Inbox and Done, overdue and in-progress sections, sidebar counts. Tests for the date ranges. Try SwiftData sectioned queries. | The full main window. | 2 days |
| 3 | Capture panel and global hotkey: `NSPanel`, `KeyboardShortcuts`, Settings pane with recorder. Verify the Swift 6 build and the sandboxed hotkey. Verify that Control-Option-Space does not clash with the system's "Select next input source" shortcut; if it does, make Option-Space the default. | Capture from any app. | 1.5 days |
| 4 | Date parser (pre-pass plus `NSDataDetector`), date chip in the panel, parser in the date popover. Tests from the table in section 6. | "fri" works. | 1 day |
| 4.5 | Views rework (open question 19): Inbox, Today, Upcoming, Done; one home per task; Upcoming in five sections from tomorrow; `⌘1`–`⌘4`. Property test for the one-home rule. | Every task in one place. | 1 day |
| 5 | Links: paste handling, clipboard title, per-host rules, a `URLSession` fetch of the page's HTML only (section 7) with the login-page check, link chip, clipboard hint via the detect API. Tests for the host rules. Verify the detect API, clipboard titles, and the fetch under strict concurrency. | Pasted links get titles. | 2 days |
| 6 | Polish: launch at login, empty states, keyboard shortcuts, VoiceOver labels, Liquid Glass pass on panel and window, Search (`⌘F`: one global search in the toolbar's system search field, section 8.2.1 and RESEARCH Part 4; `Search` rules and tests in `DootCore` first, then `.searchable`, with `↓`, `Esc` and focus checked by drive) and Window > Today `⌘0`. | **v1: daily-driver quality.** | 1 day |
| 7 | Final app icon in Icon Composer. | A real icon. | 1 day |
| 8 | App Store preparation, following section 12.1: privacy manifest, `LISTING.md`, screenshots, site with privacy and support pages, review notes and recording, security pass, TestFlight, submit. | Submitted. | 2 days |
| 1.1 | Anytime and All (user decision 2026-12-14): the Inbox holds unsorted tasks only, Anytime the sorted undated ones, All every open task; Move to Anytime / Inbox `⇧⌘M` and drag to the sidebar; `⌘1`–`⌘7`. Rules and tests in DootCore. | The Inbox can be emptied. | 1 day |

Total: 9.5 days to v1, 12.5 days to submission.

### 13.1 Milestone 0 in detail

The setup copies the structure of WorkedEnough (`/Users/amree/Workspaces/Personal/workedenough`; read its `README.md`, `Makefile` and `project.yml` first). Create nothing that a later milestone owns: `web/`, `scripts/asc`, `wrangler.jsonc` and `docs/appstore/` arrive in M8.

**Layout**

```
apps/Doot/                  the app: a SwiftPM executable
  Package.swift             depends on DootCore and KeyboardShortcuts; Swift 6 mode; macOS 27
  Sources/Doot/
    Resources/              Info.plist, Doot.entitlements, Doot-MAS.entitlements,
                            Assets.xcassets (accent colour), Doot.icon
packages/DootCore/          pure logic and its tests
Makefile
project.yml                 XcodeGen spec, the source of truth; Doot.xcodeproj is git-ignored
ExportOptions.plist         method app-store-connect, teamID X39HY3TPLT, uploadSymbols
CLAUDE.md                   agent notes: read docs/DEVELOPMENT.md first, agent rules, working agreements, where things stand
README.md                   for visitors: what it does, features, build and run, links to the docs
docs/
  PLAN.md                   this file, moved from the repo root
  RESEARCH.md               moved from the repo root
  DECISIONS.md              dated, newest first; later entries win
  RELEASE.md                status, what a person still has to check, the Playbook
  DEVELOPMENT.md            repo map, commands, test tools, where data goes, invariants
design/                     stays where it is
```

`.gitignore`: `.DS_Store`, `.build/`, `.swiftpm/`, `xcuserdata/`, `DerivedData/`, `Doot.xcodeproj/`, `*.provisionprofile`, `.wrangler/`.

**`project.yml`.** `bundleIdPrefix: dev.amree`, deployment target macOS 27.0, `DEVELOPMENT_TEAM: X39HY3TPLT`, `SWIFT_VERSION: "6.0"`, `ENABLE_HARDENED_RUNTIME: YES`, `MARKETING_VERSION: "1.0.0"`. One application target, `Doot`: `PRODUCT_BUNDLE_IDENTIFIER: dev.amree.doot.mac`, `CODE_SIGN_STYLE: Automatic`, `INFOPLIST_FILE` and `CODE_SIGN_ENTITLEMENTS` pointing into `Resources/`. Packages: `DootCore` by path and `KeyboardShortcuts` by URL at 3.1.0. One scheme that archives in Release.

**Info.plist.** Written by hand, as in WorkedEnough: `CFBundleIdentifier`, `CFBundleShortVersionString` (bumped by hand), `CFBundleVersion` as `$(CURRENT_PROJECT_VERSION)`, `LSMinimumSystemVersion` 27.0, `LSApplicationCategoryType` `public.app-category.productivity`, `ITSAppUsesNonExemptEncryption` false, `NSHumanReadableCopyright`. No `LSUIElement`.

**Entitlements.** Two files, as in WorkedEnough: `Doot.entitlements` for the ad-hoc local build and `Doot-MAS.entitlements` for the store. Both hold `app-sandbox` and `network.client`, and nothing else.

**Makefile targets**

| Target | Does |
|---|---|
| `build`, `run` | `swift build` in `apps/Doot`; `run` starts the binary unbundled. |
| `test` | `swift test` in `packages/DootCore`. |
| `app`, `open`, `install` | Build a sandboxed, ad-hoc signed `Doot.app`; `install` copies it to `/Applications` and relaunches it. |
| `snapshots` | Debug builds only: `Doot --snapshots <dir>` renders every screen, light and dark, from a seeded in-memory store. |
| `xcodeproj` | `xcodegen generate`. |
| `archive`, `upload` | Strip the quarantine attribute, archive with `CURRENT_PROJECT_VERSION=$(git rev-list --count HEAD)`, export the `.pkg`, upload with `altool` using the key from 1Password. |
| `store-shots`, `site` | Added in M8: headless Chrome renders `docs/appstore/shots.html` to 2880x1800 PNGs; `wrangler deploy` publishes `web/`. |
| `clean` | Removes the build directories and the generated project. |

**Working agreements** (into `CLAUDE.md`, from WorkedEnough's): small commits, with the relevant doc updated in the same pass. New decisions go in `docs/DECISIONS.md` with a date. A new or changed rule goes into `DootCore` as a pure function with its test, before or alongside the wiring.

**Where Doot differs, and why**

| WorkedEnough | Doot | Why |
|---|---|---|
| Menubar app, `LSUIElement`. | Dock app with a main window. | Decided on 2026-12-10. The `-sectcreate __info_plist` linker flag in `Package.swift` is still worth copying, so the unbundled `make run` binary has a bundle ID. |
| Plain files, with `FileStore` inside the core package. | SwiftData. The `@Model` class and `ModelContainer` stay in the app; `DootCore` takes plain values (a date, a status, a URL). | `swift test` stays fast and needs no store. View membership is tested as a pure function of the due date and status. |
| `WORKEDENOUGH_DATA_DIR` points a debug build at another folder. | `DOOT_STORE` (a path, or `memory`) does the same for the SwiftData store, in debug builds only. | Keeps `make run` and `make snapshots` off the real store. It is compiled out of release builds, as the security pass requires. |
| `make app` assembles the bundle by hand from `swift build` output plus an `.icns` file. | Try the same first. **Verify** in M0. The fallback is `make app` and `make install` through `xcodebuild` on the generated project. | Three things may need Xcode's build steps: the Icon Composer `.icon` file, the asset-catalog accent colour, and the resource bundle inside `KeyboardShortcuts`. Also verify that `swift build` expands the SwiftData macros. |
| No dependencies. | One: `KeyboardShortcuts`, declared in both `apps/Doot/Package.swift` and `project.yml`. | Section 7. Pin the same version in both. |
| Sandbox plus user-selected files. | Sandbox plus `network.client`. | Link titles (section 5). No file access. |
| `make snapshots` is the UI check. | It checks layout only. | The offscreen renderer cannot draw glass, and Doot's sidebar, toolbar and panel are glass. Check those on screen. |
| Minimum macOS 26. | Minimum macOS 27. | The user wants the latest stack. |
| `docs/SITE.md`. | Not created in M0. | The site is M8 work; add the file with it. |

`make run` is unbundled and unsandboxed. The sandboxed hotkey (M3) and launch at login (M6) are tested with `make install`.

## 14. Open questions

Each has a default that the plan already assumes. Nothing is blocked on these.

1. **Name.** Decided: Doot (working name). It replaced Plonk; the mockups keep it swappable in one tweak.
2. **Minimum macOS version.** Decided: macOS 27.0, for the latest stack. WorkedEnough ships on 26; Doot does not follow it.
3. **Default hotkey.** Decided: Option-Space, changeable in Settings. It was Control-Option-Space; M3 found that the system's "Select next source in Input menu" uses it (enabled in `com.apple.symbolichotkeys`, key 61), so the fallback applies (2026-12-10).
4. **Accent colour.** Decided: indigo (#5B5BD6), used in the mockups and the icon.
5. **Deadlines with a time of day.** Decided: date only in v1; a typed time such as "fri 3pm" sets Friday and the time is ignored. Adding times also means deciding about reminders and notifications.
6. **Where In progress tasks show.** Superseded by 19 (2026-12-10): in Today only, whatever the date.
7. **Overlapping time views.** Superseded by 19 (2026-12-10): there are no range views; Upcoming's sections do not overlap.
8. **How long Done tasks stay visible.** Default: dimmed in place until the end of the day they were completed, then only in the Done view. Done tasks are never auto-deleted.
9. **Fetching link titles over the network.** Default: on, with a Settings switch to turn it off. With it off the app makes no network requests at all.
10. **Capture beyond paste.** Default: none in v1, as you decided. If you later want one more route, App Intents (Shortcuts and Spotlight) is the cheapest, then a Share Extension for Safari.
11. **Bundle ID prefix and developer account.** Decided (2026-12-10): `dev.amree.doot.mac`, team `X39HY3TPLT`, automatic signing. It matches WorkedEnough's `dev.amree.workedenough.mac`.
12. **Pricing and distribution.** Decided (2026-12-10): free on the Mac App Store, all territories, category Productivity. No purchases.
13. **iCloud sync later.** Default: no. It can be added as an opt-in setting without changing the data model.
14. **Mini month grid in the month views.** Decided: removed. It was tried in the mockups and dropped for simplicity; the month views are plain lists grouped by day.
15. **Shortcut for Set Date.** Decided: Shift-Cmd-D. Cmd-S is left unbound. (Superseded 2026-12-14: Cmd-D sets, Shift-Cmd-D clears; DECISIONS.)
16. **Scope adds from the research** (command palette, one day later or earlier, Copy Link, drag and drop). Decided: all skipped for v1; listed under "Later" in section 4.
17. **App icon.** Decided: concept 1, the two glass beads. Master at `design/icon.svg`; build notes in section 11.
18. **What Return does on a search result.** Default: it opens the card in place, as in every list. The brief for the search research asked for the other behaviour: Return leaves the search and shows the task in its view (a task in no view opens in place). M6 builds the default unless told otherwise; RESEARCH Part 4, section 6, has the reasons.
19. **Dated and undated tasks: one home per task.** Decided by the user (2026-12-10): yes, as recommended; built in milestone 4.5 (section 3.4, DECISIONS). The user found the overlapping views noisy in the M4 build: the same task shows in up to four sidebar views. Recommended: replace This Week, Next Week, This Month and Next Month with one **Upcoming** view, sectioned This Week / Next Week / This Month / Next Month / Later, so the sidebar is Inbox, Today, Upcoming, Done (Cmd-1 to Cmd-4) and every open task is in exactly one of the first three. An In progress task lives in Today only and shows its date. A yes replaces the answers to questions 6 and 7; question 8 is unchanged. Research, options and cost are in RESEARCH.md, Part 6; two proposal frames are on the canvas.

## 15. Sources

Mobbin screens are linked in section 8.1. Other sources used:

- KeyboardShortcuts: https://github.com/sindresorhus/KeyboardShortcuts (README; version from `git ls-remote --tags`)
- macOS 27 release notes: https://developer.apple.com/documentation/macos-release-notes/macos-27-release-notes
- WWDC26 AppKit session: https://developer.apple.com/videos/play/wwdc2026/289/
- SwiftData in the 27 releases: https://mjtsai.com/blog/2026/06/23/swiftdata-in-appleos-27/
- Pasteboard privacy and the detect API: https://mjtsai.com/blog/2025/05/12/pasteboard-privacy-preview-in-macos-15-4 and the `NSPasteboard.h` header in the macOS 27.2 SDK
- Name clashes (App Store listings):
  - Plonk: AR TV Screen Sizer: https://mwm.ai/apps/plonk-ar-tv-screen-sizer/6766705243
  - Boop: https://apps.apple.com/app/id1518425043
  - To Dos: TA-DA!: https://apps.apple.com/ca/app/to-dos-ta-da/id1645441350
  - Dibs Mobile: https://apps.apple.com/nz/app/dibs-mobile/id1617912719
  - Pounce - Pet Photo Editor: https://apps.apple.com/us/app/-/id1537466540
  - Bonkmark: https://apps.apple.com/ca/app/bonkmark/id6736961346
  - Magpie for macOS: https://alternativeto.net/software/magpie-for-macos/about/
  - Tack (Mac): https://desktopinsights.com/apps/tack
  - Docket - Task Manager: https://apps.apple.com/us/app/-/id6762562443
  - Kept: Task & Habit Tracker: https://apps.apple.com/us/app/id6760225477
