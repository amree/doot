# Release

Doot is not released. This file tracks what is built, what a person still has to check, and (from M8) the playbook for shipping to the Mac App Store.

## Where things stand (2026-12-10)

| Milestone (PLAN section 13) | Status |
|---|---|
| 0. Project setup | Done. A sandboxed placeholder app launches; `make test` passes. |
| 1. `TodoItem`, Inbox list, add, edit, Done, delete with Undo | Done. Keyboard flow checked with `make drive`. |
| 2. Statuses, dates, the time views | Done. Every keyboard path checked by a `make check` drive script. |
| 3. Capture panel and global hotkey | Done. Every panel and Settings keyboard path checked by a `make check` drive script; a real hotkey press is on the human list. |
| 4. Date parser and date chip | Done. Every row of PLAN 6's table tested; the chip and the popover's field checked by `make check` drive scripts. |
| 4.5. Views rework: Inbox, Today, Upcoming, Done; one home per task | Done. The one-home rule is a property test over generated tasks and days; the views by keyboard in `make check`. |
| 5. Links | Done. Paste, chips, title resolution, the fetch and the Linear touches are in DootCore with unit tests; key routing, the panel and the network gate in `make check`. The clipboard hint, clipboard titles and a real fetch are on the human list. |
| 6. Polish, search, notes, appearance (v1) | Done. Search, notes, appearance and the shortcut map are in DootCore with unit tests; key routing, the search field, the note's Tab keys, Appearance, ⌘/ and ⌘0 in `make check`. Glass, the completion animation's look and VoiceOver are on the human list. |
| 7. App icon | Done (2026-12-11): the final layered `Doot.icon` (glass beads, light, dark and tinted fills) is written as files and compiles through both builds; [ICON.md](ICON.md). The Dock check in every appearance is a person's. |
| 8. App Store preparation | Local part done: privacy manifest in both builds, `make store-shots` and `make site`, seven real screenshots, listing, review notes, site files. Signing, the site deploy, App Store Connect and the submission are a person's (below). |

## 1.1: Anytime and All (2026-12-14, not released; 1.0.0 is in App Review)

### Verified

- [x] Rules in DootCore with Swift Testing: homes (`leftInbox`), All's sections and counts, Move (⇧⌘M) with undo and redo, multi-select, Todo only, off on a new card, the date-sorts rule (and tasks dated before 1.1), new-task defaults per view, capture, Recover, drag's ids and the drop. `make test`: 668 core tests and 2 app tests (the mapping test covers `leftInbox`).
- [x] `make build`, `make xcbuild`, and `make preflight` on `make app APP=<scratch>` pass, with an "Unreleased" section in CHANGELOG (preflight reads the newest numbered heading). MARKETING_VERSION is still 1.0.0.
- [x] Drive scripts updated in text for the new keys (`views.drive` walks ⌘1–⌘7, Done ⌘5, Recently Deleted ⌘7); **not run**.

### Still needs a human

- [ ] `make check` and `make snapshots` (the drive scripts above were edited, not run; no snapshot shows Anytime or All yet).
- [ ] Open your real store with this build: undated tasks still in the Inbox, nothing lost (lightweight migration of `leftInbox`).
- [ ] ⇧⌘M in the Inbox, Anytime and All with real key presses; the Task menu's title changes ("Move to Anytime" / "Move to Inbox") and is off in Today, Upcoming, Done and during a search.
- [ ] Drag (Doot's own drag type, declared in Info.plist): one row and a multi-selection onto Inbox and Anytime in the sidebar; dragging a row into TextEdit gives nothing; text dragged from another app is not accepted; no drag in Done or Recently Deleted; the right-click Move item (the drop highlight, a dated task losing its date, ⌘Z); dragging a row must not break click and ⇧-click selection in the list, and clicking sidebar rows still selects views.
- [ ] Going back to a 1.0 build on a store 1.1 has opened: SwiftData may drop `leftInbox`, and Anytime tasks would be back in the Inbox. Test on a copy of the store.
- [ ] The sidebar's three groups and symbols (`square.stack`, `list.bullet`) in light and dark; ⌘1–⌘7, ⌘} ⌘{ and the View menu agree.
- [ ] **Command chords under a capture-panel pill popover** (over another app): with the panel's date or link pill popover open, ⌘N, ⌘1, ⌘T, ⌘⌫, ⌘Q do nothing to the main window or Doot; ⌘V, ⌘A, ⌘Z work in the link field.
- [ ] **Status on a ⌘N card by ⌥⌘1/⌥⌘2/⌥⌘3 or its circle** shows in the pill and is kept on Return; ⇧Return keeps a picked or typed date for the next task, not the status or link.
- [ ] **Empty pills' contrast** ("Add date", "Add link" at 0.8 on the panel's glass and the card) in light and dark, with Increase Contrast.
- [ ] **Queue 1–4 review, needs a person**: a row's context menu shows chords only (⌥⌘3 for Done, ⌘D, ⌘T, ⌘⌫…); with the menu closed, D, O, S, T, Space and ⌫ act only on the focused list; the toolbar's help tags list their keys; drop on the sidebar in a short window that scrolls and with System Settings' Large sidebar size; drag a row, then click, ⇧-click, ⌘-click and double-click rows (selection and opening still work); select text in an open card (no drag starts); the drag picture in dark mode; a drag near the list's top or bottom does not scroll it (known limit). ⌥⌘2 twice in the Inbox leaves the row where it was.
- [ ] **Row dragging (AppKit drag source, 2026-12-15; real drags verified with `dragtest/dt.sh`: reorder, Inbox/Anytime top/middle/bottom, multi-selection, Esc mid-drag, clicks, text selection, a title-bar drag over a scrolled list)**: still for a person: the card in light mode; dragging a row into TextEdit gives nothing; a drag in a long list near its edge (no auto-scroll, known limit); a trackpad drag (tap-and-drag, force click) starts a drag and a tap still selects.
- [ ] **Plan for Today, review round**: open a store from before 1.1 (nothing planned, order unchanged); ⌘T on a ⌘N card (pill "Planned", card stays, ⌘Z), on a Done row (off), on an In progress planned row ("Unplan"); drop a planned task on Anytime (it leaves Today); ⇧⌘T on a planned task (it leaves Today); drag a planned row above a due-today row in Today; the date popover's Plan for Today row (look, focus, ⌘T while the popover is open); VoiceOver "planned for today" and the header counts; the edited `card.drive` and `inbox.drive` still pass (`make check`). **Live site, for 1.1:** `web/index.html` lines 113 and 199 say "Due today ⌘T": change to "Plan for Today ⌘T" when 1.1 ships (not before: 1.0 is live).
- [ ] **Today's counts and Due Tomorrow**: the In progress, Overdue and Today headers show their open counts (a Done row not counted), nowhere else; select two overdue rows and press ⇧⌘T (or right-click > Due Tomorrow): only those move, one ⌘Z.
- [ ] **Plan for Today**: ⌘T and T on an Inbox, Anytime, Upcoming and Today row (the menu item reads "Remove from Today" when all are planned); the row says "Planned" in Today, or its due date; a planned task due last week is under Overdue; the next day it is still in Today; ⌘Z; the date popover's Plan for Today row; Done then the next day: reopened from Done it is not in Today; a store from before 1.1 opens unchanged. VoiceOver: "planned for today".
- [ ] **Dragging rows** (user report 2026-12-15): drop a row on the sidebar's Anytime with the cursor at the top, the middle and the bottom of its row: the whole row lights up each time and takes it; the same for the Inbox; Today, Upcoming, Done, All and Recently Deleted never light up. The drag picture is the small card (glyph, title, "+N" for several, light and dark) and the cursor sits at its leading edge or middle. Reordering within a section still works with the new 2 pt line above or below the row; clicking, ⇧-clicking and ⌘-clicking rows still select; a drop onto another section or day is refused.
- [ ] **Shortcut hints**: right-click a row in each view and in Recently Deleted: each item shows its key on the right; with the menu closed, S, D, O, Space and ⌫ act only on the focused list (never in a card's field or the search field). The status, date and link popovers show their keys. Hover each pill (⌘N card and capture panel), each card chip, a row's host label, date and circle, and the toolbar's +, Search, Empty and Reschedule: a dark tooltip with keycaps after ~0.4 s, gone on leaving, clicking or typing; also over the capture panel while another app is in front; light and dark.
- [ ] **Status changes and order**: move a task to the top of Today, ⌥⌘2: it is last in In progress; ⌥⌘2 again: last in Today; ⌘Z puts it back at the top. Start a task in the Inbox (kept in place, it keeps its row), switch to Today: last in In progress.
- [ ] **Hold ⌥⌘↑ past the top of a group** (and ⌥⌘↓ past the bottom): the row stops at the edge and the selection does not move on. After a move, ⌘Z and ⇧⌘Z select only the moved rows. A task moved to the top of the Inbox, then sent to Anytime or given a date, lands last there.
- [ ] **Manual order** (none run): drag one row and a selection within the Inbox, Anytime and Today's Today section; the drop line shows where it lands; a drop onto another section or another day snaps back; ⌘Z undoes ("Undo Move"); ⌥⌘↑ ⌥⌘↓ and their Task menu items (off at the group's edge, with a card open, in Done, Recently Deleted and a search); **dragging a row onto the sidebar's Inbox or Anytime still moves it** (the drag is now the list's own, with an item provider); no drag in Done or Recently Deleted; a relaunch keeps the order; a store from before 1.1 opens in the same order as before.
- [ ] **Service icons**: a row, a card chip and a new task's pill for each of GitHub (and a gist), Basecamp, Google Docs, Sheets, Slides, Linear, Slack (a workspace link and `slack://`), and a plain link (the chain), in light and dark and on a selected row (white); sized like the chain beside it, not heavier. VoiceOver: "GitHub link, github.com/…". App Review 5.2 (intellectual property): the marks only identify the linked service (THIRD-PARTY-NOTICES.md); be ready to say so.
- [ ] **If App Review or Slack objects to Slack's mark** (taken from Simple Icons 15.0.0; removed in 16.0.0): set `case .slack: nil` in `LinkService.assetName` (one line) and update `LinkServiceTests.namesAndAssets`; Slack links then show the SF Symbol `number`.
- [ ] **Read GitHub's and Slack's brand guidelines** before submitting 1.1 (the marks are their owners' trademarks; Simple Icons' CC0 does not cover the brands).
- [ ] **Service icons, by eye** (from a bundled build, not `make run`, which draws the chain): their weight beside the text at 9, 10 and 12 pt; vertical alignment with the host text and the pill text; Docs, Sheets and Slides told apart at row size; the tint on a selected row (white), a dimmed row (an open card's list), a Done row and in Recently Deleted; a VoiceOver read-through of a row, a chip and a pill for each service; screenshots for 1.1 taken from a bundled build.
- [ ] **Click inside, then at once click another row** (or the search field): the card closes, keeping what was typed (grace 0.3 s, used once).
- [ ] **The click recorder on cards and the panel** (a zero-distance drag gesture): pills, the status circle, row selection and drag-selecting text in the note still work, on a ⌘N card, a saved card and the capture panel.
- [ ] **Undo on a ⌘N card**: pick 14 Dec on the pill, ⇧⌘T, ⌘Z: 14 Dec; type "Pay rent mon", ⇧⌘T, ⌘Z: Mon, "mon" tinted again; In progress on the pill, ⌥⌘3, ⌘Z: In progress; in Today type "x mon", ⇧⌘T: ⌘Z gives Mon back. ⌘T on a ⌘N card plans its draft (the date pill reads "Planned") and keeps the card open (1.1; these steps used ⌘T for Due Today before Plan for Today).
- [ ] **A click inside an open card never closes it** (user report 2026-12-14): on a ⌘N card and a saved task's card, click the padding, the space around the pills and chips, the hints, and each pill: the card stays, the title has the keys again (or the pill's popover opens); a click on another row or the sidebar still closes the card, keeping what was typed. In the capture panel the same clicks keep it open with the keys in the title.
- [ ] **Pills on new tasks**: in the capture panel (over another app) and in a ⌘N card: the row shows Status, Add date, Add link; type "fri" and paste a link: the pills fill; click each pill: its popover opens on the draft, the panel stays up while it has the keys, Return/Esc in it gives the keys back to the title, a click in another app hides the panel; pick In progress and save: the task is in Today; the date pill's x on a typed date falls back to the view's day in Today, a second x empties it; the link pill on an empty title takes the host title; Tab still goes title → note; VoiceOver reads "Status, Todo", "Date, add date", "Link, add link". The panel's height is unchanged.
- [ ] **⌃L**: on a selected row, an open card, a ⌘N card and in the capture panel; in a card's title ⌃L no longer centres the selection.
- [ ] **Hold J and K** on the list: the selection keeps moving; holding Space, S or C does not repeat its command; the arrows still repeat.
- [ ] **Every new key no drive script covers**: G I, G E, G X (and G then ⌘1 cancels the G), C, /, ?, #, ⇧D, ⌘K, ⌘C, ⌥⌘C, picking in the status popover with 1/2/3 and with arrows and Return; ⇧⌘S on a ⌘N card opens its status pill's popover, and Esc on the card then leaves the window working; on a Russian layout S, J and ⌘K by their key places.
- [ ] **Linear's keys** (none run): ⌘K opens Search from the list and from an open card, and does nothing in the capture panel or Settings; ⌥⌘1/2/3; S and ⇧⌘S open the status popover (1 2 3, ↓ ↑ Return, Esc) on a row, two rows and the card's chip; the circle still toggles Done; ⌘D, D and ⇧D open the date popover, ⇧⌘D clears; G I, G E, G X (and G then T still sets today); C, /, ?, #; ⌘C on rows then paste into TextEdit (title, link below), ⌘C in a card's title copies the text, ⌥⌘C; type-to-select and the arrows in the list still work; none of the bare letters type into the capture panel's field wrongly. On a non-US layout: ? and #.
- [ ] **Link popover**: ⌘L on a row and on an open card; click the card's link chip ("Add link" when empty) and a row's host label; with a card open, another row's host closes the card first; the field is focused with its text selected; Return saves, Esc cancels, an emptied field removes, Remove Link, Open; "example.com" shows the inline message; ⌘↩ in the field does not close the card; **with Fetch Link Titles on, `nettop` shows no request on opening the popover or while typing a link, one after pasting a link or pressing Get Page Title**; "Use title: …" renames in one ⌘Z step (also with the card open: closing keeps the new title, and ⌘Z then ⌘↩ keeps the old one); off, nothing is fetched and Get Page Title is not shown.
- [ ] **Privacy text for 1.1 (a person, for the site and the review)**: `web/privacy.html` line 76 and `docs/appstore/REVIEW_NOTES.md` (the reviewer note's "pasted, or typed and followed by a space") gain the link popover's case: a page is also fetched when a link is pasted into a task's link popover or its Get Page Title button is pressed; never on opening it or while typing. Also: a link set through a new task's link pill on an empty title fetches the page's title, as a typed link followed by a space does. Not changed now (1.0 is live).
- [ ] **Link popover, more**: ⌘L is off for two selected rows and in Recently Deleted; on a ⌘N card it opens the link pill's popover. VoiceOver: the chips ("Link, …", "Add link") and the row's "Add link" / "Edit link" / "Open link" actions. The field: select all and paste a sibling link fetches once; typing, ⌘Z, dictation and an input method never fetch; no autocorrection or smart quotes in it.
- [ ] **Dock badge** (not run): the badge equals Today's sidebar count at all times, and is gone at 0: one due today shows 1; several, some overdue, show the sum; an In progress task with no date or a later date adds one, as it does to Today; one started in the Inbox and kept in place there joins when it moves to Today; marking one done, deleting one, ⌘Z and a task added from the capture panel with the main window closed update it at once; leave Doot running past midnight (or change the clock) and tomorrow's tasks join the count; Settings' Show count on Dock icon and Doot > Show Count on Dock Icon turn it off and on at once and agree; no notification permission alert at any point.
- [ ] **Due today alert** (not run; needs a real .app): off at first and no permission prompt at launch; switching it on asks, and with two tasks due today the banner comes at once; close and open the laptop the same day: nothing, also after quitting and relaunching Doot; the next day with a task due, opening the laptop shows it after you sign in, not behind the lock screen; a day with nothing due shows nothing; with Doot in front the banner still shows; clicking it opens Today, also after ⌘W; with permission refused, the caption in Settings points to System Settings, and allowing it there then coming back to Doot sends the alert; with only the display asleep overnight (no lock), waking it shows the alert; yesterday's alert leaves Notification Center on a day with nothing due; the menu item and the switch agree.
- [ ] **Task age** (not run): in Anytime and All, a task 6 days old shows nothing, 7 days "1w", older "3w", "2mo", "1y" (set a task's `createdAt` back in a copy of the store); left of the due text, grey like it, white on a selected row, in light and dark and with Increase Contrast; none on Done rows in All, in search results, or in Inbox, Today, Upcoming; the help tag says the day it was added; a narrow window still shows the title; VoiceOver reads "…, added 3 weeks ago" last; snapshots seed tasks minutes old, so no frame shows an age (no drive `expect` reads row text either).
- [ ] The 1.1 listing lines in docs/appstore/LISTING.md ("Draft for 1.1") and new screenshots before submitting 1.1.
- [ ] **Do not run `make site` until 1.1 is approved**: `web/shortcuts.html` is already regenerated for 1.1 and would publish Done `⌘5`, Recently Deleted `⌘7` and `⇧⌘M` to 1.0 users. Before that deploy, change by hand `web/index.html` lines 161–165 (the view list: "Everything without a date", Done `⌘4`, Recently Deleted `⌘5`, no Anytime or All) and `web/support.html` line 74 (Recently Deleted `⌘5`).

## Release tooling (2026-12-11)

### Verified

- [x] `make preflight` (`scripts/preflight.sh`): every check passes on `make app`'s output (sandbox and network.client only, hardened runtime, privacy manifest, Info.plist keys, icon in `Assets.car`, no debug strings, no quarantine, bundle ID as in `project.yml`). On the unsigned Xcode Debug build it fails on entitlements, runtime and the debug strings, as it should.
- [x] `make archive` and `make upload` in the Makefile (WorkedEnough's, plus `preflight --store` on the exported app). `make -n` only; neither was run, and `make -n upload` no longer calls `op`.
- [x] `--store` (docs/reviews/release-tooling.md): fails `make app`'s ad-hoc build on the identifiers, the signer and the profile; on WorkedEnough's real export the signer, profile and `codesign --verify --strict` checks pass.
- [x] One version: preflight fails when Info.plist, `project.yml` `MARKETING_VERSION` and CHANGELOG's top entry differ (tried with each one changed).
- [x] Icon beads at 328 / 696 in every SVG and the favicon; the compiled `Doot.icns` shows two shapes at 16 and 32 px.
- [x] 1.0.0 in Info.plist, `project.yml` and LISTING.md; `CHANGELOG.md`; What's New in LISTING.md (388 characters).

### Still needs a human

- [ ] **`make upload`**: the first team-signed archive. Check `preflight --store` passes on the exported app (Playbook).

## Trash review fixes (docs/reviews/trash.md, 2026-12-10)

### Verified

- [x] `make test`: 463 core tests (new: the sheet's pending ids, commands and menus off under it, `purgeDue`, the purge keeping what undo names, search labels, the clamp). `make check`: 29 drive scripts (new: `confirm-sheet`, the review's two sequences; `recently-deleted`'s purge part rewritten) and 5 relaunch scripts.
- [x] Under a sheet the menus read disabled (drive `menu` step): New Task, Delete, Delete Immediately, Empty, the views, the Task menu.
- [x] Panel chips at the title's text; store screenshots 1–7 re-taken with the Recently Deleted sidebar row and looked at.

### Still needs a human

- [ ] A real midnight (or wake past it) purging, and a manual clock change not purging.
- [ ] The sheet when the main window is closed and Settings or Keyboard Shortcuts is in front (review "Unverified").

## User requests: note alignment, Recently Deleted, ⌘⌫ in a card (2026-12-10)

### Verified

- [x] `make test`: 455 core tests (new: `RecentlyDeletedTests`, `FieldOwnsTests`, drive alert parsing), 2 app tests (the round trip carries `deletedAt`). `make check` passes with 28 drive scripts (new: `recently-deleted`, `card-cmd-delete`; `views` and `inbox` updated) and 5 relaunch scripts.
- [x] **Note alignment**: measured at 2x, the note's first character is at the title's x in the ⌘N card (566/566 px), an open card (565/566) and the panel (351/350, different font sizes).
- [x] **⌘⌫ in a card's title or note, and in the search field**, clears to the start of the line; no task is deleted (`card-cmd-delete.drive`).
- [x] **Recently Deleted** by keyboard: ⌫ to it, ⌘Z back, the sidebar by arrows, ⌘5, read-only rows, ⌘⌫ Recover and its undo, Delete Immediately (⌫, ⌥⌘⌫) and Empty (⇧⌘⌫) with their sheets cancelled by Esc and by the button, confirmed by Return and by the button, Empty off at zero, ⇧⌘⌫ and ⌥⌘⌫ swallowed in a card field, the purge on the 30th day after (`recently-deleted.drive`). Screenshots, light and dark: `.build/drive/*-recently-deleted*.png` (`scripts/recently-deleted-screenshots.drive`); snapshots 17 and 18.
- [x] **Migration**: a store written by the build before this (c92ff4e, seeded, with a note) opened by the new build: all 20 tasks and the note kept, Recently Deleted 0; a delete there survived a relaunch.
- [x] `make build`, `make xcbuild`, and `make app` to a scratch path: no `--drive`, `--snapshots` or `DOOT_STORE` in the release binary.

### Still needs a human

- [ ] Real key presses in the sandboxed build: ⌘⌫ in a card's title and note and in the search field; ⌫, ⌘⌫, ⌥⌘⌫ and ⇧⌘⌫ in Recently Deleted; Return and Esc in the sheets.
- [ ] Open your real store with this build (it migrates in place; check the counts are unchanged).
- [ ] The decisions in DECISIONS (2026-12-10, user requests): Finder's keys (⌘⌫ recovers in Recently Deleted while ⌫ deletes for good, after asking), Return as the sheets' default, search scope, the undo history cleared by a permanent delete.
- [ ] Flaky once while writing it (not in the final two `make check` runs): the open card's title sometimes did not take focus right after an Esc'd ⌘N card in the same script; `card-cmd-delete.drive` now opens the existing card first.
- [ ] VoiceOver on a Recently Deleted row ("deleted, 29 days left"; Recover and Delete immediately actions) and the right-click menu there.

## User report: narrow toolbar, title to note, card title box (2026-12-10)

### Verified

- [x] `make test`: 428 core tests (new: `DraftKeys`, `SearchToolbar`, `hintsByWidth`, the `size` drive step), 2 app tests. `make check` passes with 26 drive scripts (new: `note-arrows`, `search-widths`) and 5 relaunch scripts.
- [x] **Narrow window**: below 520 pt of list width the search field is a magnifying-glass button beside +, both trailing; ⌘F expands it to a 150 pt field with focus, ↓ and Return reach the results, Esc with nothing typed collapses it, and a search ended from the results collapses it too. Minimum window 660 pt. Screenshots at the minimum (collapsed and expanded), 900 and 1400, light and dark: `.build/drive/toolbar-*.png` (`scripts/toolbar-screenshots.drive`). The ⌘N card's footer drops hints instead of wrapping at the minimum.
- [x] **↓ / ↑ between title and note** in an open card, the ⌘N card and the panel, cursor at the note's start and the title's end; ↑ on a note's second line stays in the note. "↓ Note" in the footer of the panel and the ⌘N card.
- [x] **The dark box behind the ⌘N card's title is gone** (drive shot in dark; store shot 5 re-taken from new sources with `store-shots.drive` on the Xcode debug build, then `make store-shots`; all seven looked at).
- [x] `make snapshots` looked at (search, card): the offscreen toolbar overlapped + and the field with a fixed field width; a flexible frame fixed it.
- [x] `make build`, `make xcbuild`, and `make app` to a scratch path: no `--drive`, `--snapshots` or `DOOT_STORE` in the release binary.

### Still needs a human

- [x] Review fixes-1 (all five): a spaces-only query collapses the narrow field (drive + unit test); `↓` scrolls a long note to the cursor (drive shot); sidebar capped at 220 so 220 + 440 = the 660 minimum; `search-widths.drive` now asserts the field or the button at each width and the 660 minimum (it fails with the collapse removed: checked with a mutant); the one-off `swift test` failure was `tenThousandTasksQuickly` on a loaded machine, now bounded at 500 ms. Also `↑`/`↓` wait while an input method has marked text (unit test; no real input method driven).
- [ ] **A real input method** (Japanese, Pinyin) composing in a title or note, pressing `↓` / `↑` mid-word.
- [ ] **Click the magnifying glass** in a narrow window (drive presses ⌘F, which calls the same `beginSearch`), and drag the window narrower and wider with a search typed.
- [ ] Flaky once in four `make check` runs: `capture-over-card.drive` (passed alone twice and in the next full run); the 452 pt saved window height that broke `card.drive` is fixed (drive now starts at 900 x 600).

## Release prep, local part of M7 and M8 (2026-12-10)

### Verified

- [x] `make test`: 422 core tests (new: `seed demo` parses as its own step), 2 app tests.
- [x] **Demo seed** for store images: `seed demo` (debug only, `SampleData.seedDemo`), 23 neutral tasks dated from today, links only to doot.amree.dev and example.com hosts. Covers Inbox, Today (In progress, Overdue with Reschedule, Today, a done row), Upcoming (every section), Done, a note, link hosts, search results.
- [x] **Screenshots**: `scripts/store-shots.drive` takes real window captures from the Xcode debug bundle (indigo accent), light and dark, into `docs/appstore/src/` (22 PNGs). `make store-shots` renders `docs/appstore/screenshots/1–7.png`, 2880×1800, no alpha: capture panel with date chip (light), Today (light), Upcoming (dark), date popover (light), pasted link card (dark), search (light), Settings (dark). Every PNG looked at. The panel and popover shots are screen areas, so drive now puts a plain backdrop behind them and moves the window to the top left: a first run showed a terminal and then a notification banner in those shots.
- [x] **Privacy manifest** `Resources/PrivacyInfo.xcprivacy`: no tracking, no domains, no collected data, UserDefaults `CA92.1` (Doot's settings and KeyboardShortcuts' stored shortcut; KeyboardShortcuts 3.1.0 ships no manifest and uses no other required-reason API). Inside both bundles: `make app` (copied before signing) and `make xcbuild` (XcodeGen picks it up as a resource). The release binary has no `--drive` or `DOOT_STORE` strings; entitlements are app-sandbox and network.client only.
- [x] **Icon**: the final `Doot.icon` (2026-12-11) compiles through `make app` and `make xcbuild` into the same `Doot.icns`; `Assets.car` holds light, dark and tintable variants. Rendered with Icon Composer's `ictool` in all six appearances at 1024, 128, 32 and 16 px, and from the built bundles at 16 to 1024 px (light only; Icon Services ignored the requested dark appearance): two beads at every size, a half-tone gap at compiled 16 px.
- [x] `make store-shots` and `make site` in the Makefile, as in WorkedEnough. `make site` was not run.

### Still needs a human

- [ ] **The icon in the Dock** in light, dark, clear and tinted ([ICON.md](ICON.md)), and whether the half-filled left bead stays: it echoes the In progress glyph, which the HIG warns about.
- [ ] **Look at the seven screenshots** before uploading them (`docs/appstore/screenshots/`): the copy, the order, and whether the panel shot (over Doot's own window, not another app) is the one you want first.

## M6 review fixes (2026-12-10)

### Verified

- [x] `make test`: 421 core tests, 2 app tests. New: numeric and IPv6 hosts, private addresses (v4, v6, mapped), a name resolving private not fetched, a redirect to one refused, the User-Agent, the capture shortcut in the shortcuts window, the review's surviving mutants.
- [x] `note-undo.drive`: the review's ⌘Z sequence crashed (exit 139) before the fix and passes after; no new Doot crash report.

### Still needs a human

- [ ] **⌘Z in the card and the panel by hand**: typing undo in the title and the note, then the list's undo once the typing is undone; no crash after closing a card with a note.

## Milestone 6 (search, notes, appearance, polish, the M5 review, 2026-12-10)

### Verified

- [x] `make test`: 414 core tests and 2 app tests, none disabled. New: `SearchTests` (anywhere in a word, case and accents, every word across title, link and note, host-only and note-only matches, blank query off, no dates, highlight ranges, live then Done newest first with no task twice, the row's place text, VoiceOver labels, 10,000 tasks matched, grouped and sorted in about 35 ms in a debug build against a 50 ms bound), `ListStateSearchTests` (first result selected, Esc and emptying restore the view's row, commands on results from any view, view keys and ⌘N leave the search, ⌘F closes the card keeping it, undo inside and outside the results, a rename that stops matching), `NoteTests` (card and new-task notes saved trimmed, undo and redo, "Edit Note"/"Revert Note", a note without a title beeps or is discarded with undo, ⇧Return empties it, hints in the note), `TypedNotPastedTests` and the M5 fetch and late-title tests, Appearance, the shortcut map, ⇧⌘↩ in `CaptureKeys`. The app test round-trips the note.
- [x] Migration: a store written before M6 opened with the new binary; every task was there (`note` defaults to "").
- [x] `make check`: 23 drive scripts plus relaunch 1 to 5. New `search` (⌘F, typing, ↓ and Return into the results, Space and ⌘Z on a result, Esc from the results and the field back to the row from before, no results keeps ↓ in the field, ⌘2 and ⌘3 leave a search, Return opens a result as a card) and `notes` (Tab and ⇧Tab in an existing card, Return is a new line, ⌘↩ and Esc, the ⌘N card's ⇧⌘↩, the panel's note opening on Tab and closing on ⌫, its hints, ⌘↩ saving). `settings` gained View > Appearance (stored and applied), ⌘/ and Esc, ⌘W then ⌘0. `capture-date` gained ⌘Z restoring text (read for dates) against a paste (not read).
- [x] Menus (drive `menu`): Edit > Find > Search ⌘F, View > Appearance, Window > Main Window ⌘0, Help > Keyboard Shortcuts ⌘/ and nothing else in Help (Toggle Sidebar is gone from it). SwiftUI also lists the two windows in the Window menu, with no shortcuts.
- [x] Screenshots on the Xcode Debug bundle, light and dark, compared with the canvas frames: search results (`{light,dark}-search.png`, "Search: results"), no results (`-search-none`, "Search: no results"), a card with a note (`-card-note`, "Task open, with a note"), the panel with a note (`-capture-note`, "Capture, note open"), Settings with Appearance (`-settings-appearance`) and the shortcuts window (`-shortcuts`), in `.build/drive/` (`SCRIPT=scripts/m6-screenshots.drive`). Snapshots `11-search`, `12-search-none`, `13-card-note`. The dark card has no title box any more.
- [x] `make build`, `make xcbuild`, `make app` (to a scratch path; `strings` finds no `--drive`, `--snapshots` or `DOOT_STORE`).

### Still needs a human

- [ ] **Liquid Glass look** of the panel with its note open, the toolbar search field and the sidebar, light and dark, with Reduce Transparency on and off.
- [ ] **The completion animation**: the check changing in and the title fading over about 0.2 s; none with Reduce Motion on.
- [ ] **VoiceOver**: the result count after typing pauses ("4 results"); a result reads its place ("in Inbox", "completed Wed 9 Dec") and "has note"; the ⌘N card says "Deadline set to Friday 11 December" and "Added: …"; the note reads as "Notes"; the shortcuts window reads group headers.
- [ ] **Real keys** in the sandboxed build: ⌘F, ↓, Esc in the search field; Tab and ⇧Tab between title and note (a real ⇧Tab is `insertBacktab:`; drive sends Tab with Shift); ⇧⌘↩ in the ⌘N card and the panel.
- [ ] **Paste versus typing** (review M5 must-fix 1) with real input: ⌘Z after deleting "Call bob fri" shows the chip again; an autocorrect or a text replacement to "tomorrow" shows it; dictation; a Japanese input method; while ⌘V, Edit > Paste, right-click Paste and a drop of "Call bob fri" show none.
- [ ] **A real fetch** sends Safari's User-Agent with "Doot/1.0" (watch with a proxy), and a link to `nas.local` or `192.168.1.1` makes no request and shows no local network alert.
- [ ] **Appearance** in the sandboxed build: Dark in Settings turns the main window, the panel, the date popover and Settings dark at once, and survives a relaunch.
- [ ] **Launch at Login**: unchanged since M3; drive only simulates the switch. Still on the M3 list (the switch, Login Items, a restart).
- [ ] **An older build on the migrated store**: after running M6, opening a pre-M6 copy of Doot on the same store may drop the note column. Do not go back to an older build with notes in the store.
- [ ] **The search field by mouse**: click into it, type, then ↓ and Esc behave as from ⌘F; the field and the + button are separate capsules.

## Milestone 5 (links, the Linear touches, the features review, 2026-12-10)

### Verified

- [x] `make test`: 356 core tests and 2 app tests, none disabled. New (`LinkDraftTests`, `KeptNewTaskTests`, `ListStateLinkTests`, `LinkFetchTests`): paste, mixed paste, typed links, clipboard title vs host title vs fetched title, "user edited" tracking by range, late fetches after Return, ⇧Return and Esc, undo with no stuck spinner, ⌫ removing the link then the date, hints with a link, the clipboard hint, ⇧Return keeping the date and "Added: …" (panel and card through one path), the setting and `message:`/`slack:` gate, the URLSession fetcher against a stub `URLProtocol` (head cut, 2 MB body capped, web redirect followed, redirect to `file:` refused, non-web link never requested), charset decoding, Open Link targets and the menu flag, ⌘↩ and `O` keys, new tasks kept in place; the features review's three surviving mutants.
- [x] `make check`: 21 drive scripts plus relaunch 1 to 5. New `links` (panel and card paste, the fetch replacing the host title after the stub's delay, ⌘↩, ⌫ on the link chip, a redirect to a login page keeping the host title, a typed link at the space, paste then Return at once (the late fetch renames the saved task), Mail links not fetched, `expect fetches`/`expect requests` with the setting on (one chain per paste, two requests for the redirect) and off (none), ⌘O and `O` recording the link). Changed: `capture-other-app` (losing key keeps the text, Esc discards), `capture-date` (⇧Return keeps the chip), `new-task-date` (the task stays in the Inbox; ⇧Return keeps the chip, "Added"), `draft-both` (the same mixed paste and ⇧Return in the panel and the card).
- [x] Screenshots (drive, stub fetch): the panel with a link chip while fetching and after, the clipboard hint, and the ⌘N card with a link chip, light and dark, compared with the canvas "Capture, link pasted" and "Capture, empty": `.build/drive/{light,dark}-capture-link.png`, `light-capture-link-fetched.png`, `{light,dark}-capture-clipboard.png`, `{light,dark}-card-link.png` (`SCRIPT=scripts/link-screenshots.drive`).

### Still needs a human

- [ ] **The clipboard hint shows no privacy alert.** Copy a link in Safari, press ⌥Space: "Link on clipboard: press ⌘V" appears and macOS shows no "Doot would like to paste" alert (`detectedPatterns`; drive fakes it).
- [ ] **Clipboard titles.** Copy a link from Safari's and Chrome's address bars and paste with ⌘V: does the page title come in (`public.url-name`, `WebURLsWithTitlesPboardType`)? Also no alert on that ⌘V. Which apps supply a title (PLAN 5 step 1)?
- [ ] **A real fetch** in the sandboxed build (`make app`): paste a public GitHub issue link; the title changes within a second or two. Watch connections with the setting on and off (`nettop -p <pid>` or a proxy) to confirm one host chain per paste and none when off, before the listing's wording is final (review appstore must-fix 2).
- [ ] **A new task kept in place** (user decision): "call bank fri" in the Inbox stays grey with "Fri" until you switch views.
- [ ] **Losing focus keeps the capture**: type in the panel, click another app, press ⌥Space again: the text is back. Esc empties it.
- [ ] **Clicking** the host on a row or the link chip on a card opens the link popover since 1.1 (⌘O and its Open button open the link in the browser); Open Link in the context menu only on rows with a link.
- [ ] **VoiceOver** reads the link chip ("Link, …, remove") and announces "Added: …" after ⇧Return.

## M4.5 fix round (review fixes and user feedback, 2026-12-10)

### Verified

- [x] `make test`: 300 core tests and 2 app tests, none disabled. New: four-digit-year slash dates, "next year", "on the 3rd"; started rows kept in place and undo restoring a task's place (the M4.5 test now passes); the property test's own Upcoming oracle (the review's three range mutants fail it); ⌘N on `CaptureDraft` (typed date wins, follows the task, removed chip survives Esc and undo); the refactor review's three surviving mutants; the row's due text and VoiceOver label; every `TodoItem` field in `TaskRecord` (fails with a field on one side only)
- [x] `make check`: 20 drive scripts plus relaunch 1 to 5. New: `new-task-date` ("call bank fri" via ⌘N lands in Upcoming as "call bank"; "on 25/12/2026"; ⇧Return; Esc and ⌘Z with the chip removed; an existing title not parsed) and `draft-both` (the same typing in the panel and the ⌘N card)
- [x] Spacing: real-window screenshots of Inbox, Today, Upcoming and Done, light (Upcoming dark too), before and after; 32 pt rows, 20 pt above headers, selection 20 pt from the list's edges in every view

### Still needs a human

- [ ] **The new spacing**: does Upcoming still feel tight? (Numbers in PLAN 8.5.)
- [x] **⌘N with a date**: decided by the user in M5: the task stays in place.
- [ ] **A started row kept in place** in Inbox or Upcoming (grey, In progress glyph) until you switch views.

## Test refactor (behaviour into DootCore, 2026-12-10)

No feature changed. The main window's commands and undo (`ListState`), the capture draft (`CaptureDraft`), the popover's field (`DatePopoverState`), the menus' flags (`MenuState`) and the keys (`ListKeys`, `CaptureKeys`) moved into DootCore with unit tests; the app adapts them. DECISIONS has the details.

### Verified

- [x] `make test`: 216 tests (74 before), one disabled on purpose: undo of a Done marked from In progress does not restore its place (M4.5 should-fix 1, the next round's fix; it fails when enabled)
- [x] Before deleting anything, all 31 old drive runs (26 scripts plus relaunch 1 to 5) passed on the new build, and every step's printed state was identical to the build before the refactor
- [x] `make check`: 18 drive scripts plus relaunch 1 to 5 (26 plus relaunch before). `inbox` now also presses bare P and T, `⇧⌘I`, `⇧⌘R` and the main window's `⇧⌘Z`, and takes an insert, an update and a delete through real `⌘Z` and `⇧⌘Z`; `views` checks focus after an undo switches view
- [x] Snapshots, before and after: 17 of 18 pixel-identical; `09-card` differs from run to run on the old build too (the title's selection highlight) and matched on a second pair of runs. Real-window screenshots: Today and Upcoming pixel-identical; the capture panel compared by eye (its glass shows the live screen behind it), identical
- [x] Undo with a card open (the stored title changes under the card), then Return: same result as the old build, pinned by `undoWhileCardIsOpenThenReturnKeepsTheTypedTitle`

### Still needs a human

- Nothing new: no behaviour changed. The app's adapter (SwiftData writes, `UndoManager`) has no unit test; `inbox` drives it.

## Milestone 4.5 (views rework)

### Verified

- [x] `make test`: the one-home rule as a property test (40 seeds; up to 60 generated tasks each, six time zones including Santiago and Kiritimati, any first weekday, days near week, month and year ends): each open task in exactly one of Inbox, Today and Upcoming, in the one the four rules name; Done-today tasks in at most one; counts add up to the open tasks; undo always finds a view; Upcoming's ranges cover tomorrow on with no gap, its sections in order, non-empty, each date inside its range; ⌘N's date stays in its view. Also the Part 6 table's four days, Sunday weeks, next week running past next month, range labels, row date text. Two mutations (Today taking tomorrow; unclamped ranges) fail
- [x] Drive: `views`, `sidebar`, `new-task-views`, `status` (P in Upcoming moves the task to Today), `dates`, `card`, `date-popover`, `day-change`, `undo-other-view`, `capture-date`, `capture-keys`, `capture` updated; `⌘5` checked to do nothing
- [x] Snapshots and real-window screenshots of Today, Today with two more started, and Upcoming, light and dark, compared with the canvas frames "Proposal (Q19): Today, one home per task" and "Proposal (Q19): Upcoming, one list"

### Still needs a human

- [ ] **Week start** on Sunday in System Settings: Upcoming's This Week runs to Saturday, and is empty on a Saturday (tests cover the rule).
- [ ] **VoiceOver** on an In progress row with no date reads "…, in progress, no date"; Upcoming headers read the range ("Next Week 14 – 20 Dec").

## Milestone 4

### Review fixes and Esc in the card (verified)

- [x] `make test`: numbers with a slash or dash, phrases that look back, a time alone and a phrase followed by 's stay whole in a title (14 titles from the review); the popover reads "sat", "sun", "12/25", "3pm"; removed and pasted text ignored by range, moved with edits; the review's three surviving mutations (mon anywhere, weekend on a Saturday, no reference time zone) each fail a test
- [x] Drive: `capture-date` ("24/7 support rota", "Call mum at 3pm", "yesterday's standup notes" saved whole and undated; a removed "Friday" does not block "next friday"), `date-popover` ("sat" → Sat 12 Dec), and one script per Esc rule: `esc-new-task`, `esc-edit-title`, `esc-card-no-edit`
- [ ] **Esc in the card by a real key press** in the sandboxed build: on a new task with text it discards and ⌘Z brings it back open; on an edited title it reverts and ⌘Z puts the typed title back; Edit > Undo shows "Undo Discard New Task" / "Undo Revert Title".

### Verified

- [x] `make test`: `DateParser` for every row of PLAN 6's table ("tomorrow", "today", "fri", "friday", "next fri", "mon 9am", "dec 20", "12/25", "in 3 days", "next week", "next month"; "may deploy the thing", "read sat report", "eow" ignored), plus "dec 24", "fri 3pm", weekends, a trailing "tue", past weekdays rolling forward (Friday 11), year rollover (31 December, 23:00), past month-days moving to next year, the calendar's time zone (Kuala Lumpur against Honolulu), the last match winning, a word in the middle of a title, the title without the phrase, the chip text. A mutation (the real clock as reference) fails five tests
- [x] `make check`: `capture-date` (the chip typed key by key, the footer hints in each state, Return and ⇧Return saving with the due day into This Week (Upcoming since M4.5), ⌫ at the start removing the chip and keeping the words, a removed phrase staying removed, Esc resetting, a day change) and the parser cases in `date-popover` ("next fri" → 18 Dec, "in 3 days", "dec 24", "tomorrow", no date beeps); with the ⌫ branch switched off `capture-date` fails
- [x] Real-window screenshots on the Xcode Debug bundle, light and dark, compared with the canvas "Capture (date chip)" and "Date popover" frames: `.build/drive/{light,dark}-capture-date.png`, `.build/drive/{light,dark}-date-popover.png`. Differences, by decision: the date words stay in the field (tinted), the footer shows "⌘← ⌫ Remove date" first, no link chip until M5
- [x] `make build`, `make xcbuild`

### Still needs a human

- [ ] **The parser in the sandboxed release build, first** (`make open`): type "fri" in the panel and check the chip and the saved date, and "next fri" in the date popover. `NSSpellChecker` (the one new system dependency) talks to the system spelling service; every M4 check ran on the unsandboxed debug build.
- [ ] **⌘V in the panel** does not read dates in what was pasted (paste "Meeting notes Dec 2026": no chip); typed words after it still are.
- [ ] **Clicking the chip's x** removes the date and keeps the words.
- [ ] **VoiceOver**: the chip reads "Deadline, Friday 11 December, remove, button"; typing "fri" announces "Deadline set to Friday 11 December".
- [ ] **The phrase's tint** in the field (accent colour) reads well on the glass in light and dark, over light and dark windows.
- [ ] **Your own phrases**: the detector follows the Mac's language and region ("12/9" is 12 September in en_GB); check the phrases you use, and whether "3pm" alone meaning today is what you want.

## Milestone 3

### Verified

- [x] `make test`: `CaptureRules` (blank saves nothing; whitespace and line breaks collapse) and the new drive steps parse
- [x] `make check`: the M1 and M2 scripts plus `capture`, `capture-other-app`, `capture-keys`, `capture-over-card`, `capture-hidden`, `settings`, and `relaunch/4` and `5`, all with `expect` steps, on the `swift build` debug binary
- [x] Keys checked by drive in the panel: Return (saves to the Inbox, closes), `⇧Return` (saves, stays open and empty), Esc (discards), the hotkey's handler again (closes and discards), a blank Return and `⇧Return`, `⌘A`, `⌘Z`, `⇧⌘Z`; and that `⌘N`, `⌘1`, `⌘3`, `⌘K`, `⇧⌘K`, `⌘T`, `⇧⌘D`, `⌘⌫`, `⌘}`, `⌘,`, `⌘W`, `⌘Q` do nothing while it is key (the last would quit Doot without the filter)
- [x] The panel over Finder: Finder stays the frontmost app while the panel takes the keys, and after a save (full-screen captures show Finder's menu bar both times); losing key status closes it and discards
- [x] With a card open, a capture leaves its draft and the cursor comes back where it was; an open date popover closes with no change
- [x] Review M3 fixes: the hotkey leaves a hidden Doot hidden (`capture-hidden`); ⌘← ⌘→ ⌘⌫ work in the field; `make check` fails if the hotkey is not registered (two mutations checked)
- [x] A capture leaves the main window's view and selection alone and adds no undo step; it is undated, in the Inbox
- [x] Settings by keyboard: `⌘,` opens "Doot Settings"; Tab reaches the recorder; a press records (`⌃⌥K`), Esc cancels, `⌫` clears; Doot > Fetch Link Titles and Doot > Launch at Login flip the switches; `⌘W` gives the keys back to the main window
- [x] A capture, the recorded shortcut and Fetch Link Titles off survive a relaunch (`relaunch/4`, `5`)
- [x] The menu: Doot > About, Settings… `⌘,`, Launch at Login, Fetch Link Titles, then Services, Hide, Quit (drive's `menu` step)
- [x] ⌃⌥Space clash checked in `com.apple.symbolichotkeys`: key 61 (next input source) is enabled as ⌃⌥Space, so the default is ⌥Space (DECISIONS)
- [x] `CGEvent.postToPid` to Doot's own pid tried three ways: never delivered without Accessibility, so drive calls the hotkey's handler instead
- [x] Real-window screenshots on the Xcode Debug bundle, light and dark, compared with the canvas frames Capture, empty; Capture, filled (title line) and Settings: `.build/drive/{light,dark}-{capture-empty,capture-filled,settings}.png` (`make drive SCRIPT=scripts/capture-screenshots.drive`)
- [x] `make build`, `make xcbuild`, and `make app` (release, sandboxed; `strings` finds no `--drive`, `--snapshots` or `DOOT_STORE`). The sandboxed app launches and stores ⌥Space as its shortcut in its container

### Still needs a human

- [x] ~~Re-sign the unsigned commits~~: not needed, the user decided on 2026-12-10 to keep them unsigned.
- [ ] **Relaunch with the main window closed**: quitting with only the capture panel's app running (main window closed) relaunches with no window, as macOS restores the last windows. Decide whether Doot should always open its window at launch.
- [ ] **The hotkey pressed from another app in the sandboxed build** (the only check that a real press reaches the panel; drive checks the handler is registered and the shortcut held, not a press) (`make open`, then ⌥Space in Safari or Finder): the panel opens over that app, typing goes in, Return saves, focus goes back to the app. Pressing it again closes the panel. Drive only calls the hotkey's handler.
- [ ] **The ⌃⌥Space clash, by hand.** With only U.S. installed, ⌃⌥Space may do nothing system-wide; with a second input source it switches layouts. Decide whether ⌥Space (which then no longer types a non-breaking space in any app while Doot runs) is the default you want; record ⌃⌥Space in Settings to compare (the recorder warns about the system shortcut).
- [ ] **A recorded shortcut works**: record another shortcut in Settings, press it from another app.
- [ ] **Launch at Login**: the switch in the sandboxed, signed build adds Doot to System Settings > Login Items and starts it after a restart; turning it off there shows off in Settings and in the Doot menu after switching back to Doot; "Requires approval" shows its line and the button opens Login Items; a failed register shows its message.
- [ ] **With Doot hidden (⌘H)**, the hotkey leaves the main window hidden, and a Dock click afterwards brings it back.
- [ ] **⌃⌘Space in the capture field** opens Emoji & Symbols, and **⌘V on a non-Latin input source** pastes. Drive simulates the switch and never calls `SMAppService`.
- [ ] **`⌘V` in the panel** pastes text (drive does not touch the clipboard).
- [ ] **The panel over a full-screen app and on another Space**, and on the screen with the pointer when there are two displays.
- [ ] **Liquid Glass look** of the panel: in light appearance over a dark window the glass reads mid-grey and the footer hints measure 7.1:1 (7.8:1 in dark) since the review fixes; over light windows it should read as the canvas's pale panel. Compare with the canvas by eye.
- [ ] **VoiceOver**: the panel reads "New Task", the field "New task"; the Settings rows and the recorder are reachable.
- [ ] **Clicking**: the recorder's clear button, the two switches in Settings, a click outside the panel (discards).

## Milestone 2

### Verified

- [x] `make test`: view ranges (week start Monday and Sunday, month edges, leap February, year rollover, DST in New York and Santiago), Today's sections and their priority, day groups, Done view, sidebar counts, new-task dates, subtitles, presets, due text, day headers, link chip, drive parser
- [x] `make check`: the M1 scripts plus `views`, `status`, `dates`, `date-popover`, `card`, `new-task-views`, `day-change`, `undo-other-view`, `popover-long-list`, `popover-cmd-delete` and `sidebar`, all with `expect` steps, on the `swift build` debug binary
- [x] Keys checked by drive: `⌘1`–`⌘7` (four views, `⌘1`–`⌘4`, since M4.5), `⌘}`, `⌘{`; Space, P, `⌘K`, `⇧⌘K`, `⌥⌘K`; T, `⌘T`, `⇧⌘T`, `⇧⌘I`, `⇧⌘R`; D and `⇧⌘D`, then `↓` `↑` Return, typed preset names, Esc, and the calendar by arrows and Return; Return to open a card, the Task menu on the open card, `⌘↩` and Esc; `⌘N` in each view; `⇧⌘Z` redo
- [x] The midnight refresh: drive moves the clock and posts the day-change notification; Done rows leave and Overdue moves (`day-change.drive`)
- [x] Every M2 command is a menu item with its shortcut (drive's `menu` step): the View menu's seven views (four since M4.5), Next and Previous View, and the Task menu's eight items
- [x] Real-window screenshots on the Xcode Debug bundle (indigo accent), light and dark, compared with the canvas frames Today, This Week, Next Week, This Month, Next Month, Done, Date popover and Task open as a card: `.build/drive/{light,dark}-*.png`. Offscreen snapshots of the same screens: `.build/snapshots/`
- [x] `make build`, `make xcbuild`, and `make app` (release; `strings` finds no `--drive`, `--snapshots` or `DOOT_STORE`)

### Still needs a human

- [ ] **The right-click menu** (canvas "Status menu"): Todo, In progress, Done with a check on the current one, Set Date…, Delete. Drive cannot open a context menu, so it was not compared with the canvas; the same commands were checked through the Task menu.
- [ ] **Clicking**: the status chip's menu, the date chip and the due text opening the popover, a preset or a calendar day picked with the mouse, the link chip, Reschedule, the sidebar rows.
- [ ] **Opening the date popover with a click** (the date chip, the due text) leaves the date as it was and the popover open (review M2 should-fix 2, fixed by reading the code).
- [ ] **Travelling**: a task due 12 Dec stays due 12 Dec after changing the Mac's time zone (tests cover the rule).
- [ ] **The calendar's month arrows**: clicking them shows another month and leaves the popover open; clicking a day then picks it.
- [ ] **A real midnight** with the app open, and waking from sleep on a later day: Done rows leave, Today's date and the counts move. Drive only simulates the notification.
- [ ] **Real key presses** of the M2 shortcuts in the sandboxed build, especially `⌥⌘2`, `⌘D`, `⇧⌘D`, `⇧⌘T`, `⇧⌘R` (until 1.1: `⇧⌘K`, `⇧⌘D`, `⇧⌘I`) (drive builds them through `CGEvent` inside the app) and the calendar's arrow keys.
- [ ] **VoiceOver**: rows read "Reply to landlord about renewal, to do, 2 days late"; section headers are headers; sidebar rows read "Today, 4 tasks"; the popover's presets and the card's chips are reachable.
- [ ] **Week start**: with Sunday set as the first day of the week in System Settings, weeks start on Sunday (tests cover the rule; the app reads `Calendar.autoupdatingCurrent`).
- [ ] **Liquid Glass look** of the popover and the sidebar on screen; the card's shadow and dark surface by eye.
- [ ] **Increase Contrast**: the overdue red switches to `systemRed`.

## Milestone 1

### Verified

- [x] `make test`: `Status`, `ListRules` (visibility, order, selection after delete, J/K) and the drive script parser pass
- [x] `make build`, `make xcbuild`, and `make app` (release; `strings` finds no `--drive`, `--snapshots` or `DOOT_STORE` in the binary)
- [x] `make drive` on the Xcode Debug bundle: `⌘N`, typing, Return, `↑`, `K`, `↓`, Space, `⌫`, `⌘Z`, Return to edit, Esc, `⌘A` and `⌘↩` in the title, `⌘A` and `⌘K` on the list, `⌘⌫`, and an empty or deleted new task leaving no undo step, each with the expected rows, selection and undo title; screenshots in `.build/drive/`
- [x] Tasks saved to a file store reload on the next launch (two drive runs with `DOOT_STORE` on a scratch file, debug build)
- [x] Every M1 shortcut is a menu item (drive's `menu` step): New Task `⌘N`, Open Task, Close Task `⌘↩`, Delete `⌘⌫`, Mark as Done `⌘K`, Undo and Redo
- [x] `make snapshots`: Inbox, Inbox with a Done row, empty Inbox, light and dark; rows 28 pt, compared with the canvas Inbox frame
- [x] Review M1 (`docs/reviews/M1.md`): all must-fix and should-fix items fixed; `make check` runs a drive script for each reproducible one (long-list `⌘N`, `⌘N` while editing, quit with a title open, `⌘K` while editing, `⌘N` after `⌘W`)
- [x] Text contrast measured on real-window screenshots with the app forced to light and to dark: Done title and host on the selected row 7.4:1 (light) and 5.7:1 (dark); host, Done title and "+ New task" elsewhere 6.6:1 (light) and 7.4:1 (dark)

### Still needs a human

- [ ] **Real key presses.** Drive posts real `NSEvent`s inside the app, but nobody has pressed Space, Return, `⌫`, `⌘K`, `⌘⌫`, `⌘Z` on a keyboard in the sandboxed build. Especially `⌘K` and `⌘⌫` right after moving the selection (the stale-menu fix, DECISIONS).
- [x] **Redo with `⇧⌘Z`.** Checked by drive in M2 (`status.drive`) once shifted shortcuts were sent through `CGEvent`; a real key press is still on the M2 list.
- [ ] **Menus opened with the mouse** show the right enabled state and "Undo Delete Task"-style names.
- [ ] **Tasks survive a relaunch of the sandboxed build** (`make open`, add a task, quit, reopen). Only the unsandboxed debug build was checked, on a scratch store.
- [ ] **Clicking**: the status circle toggles Done, double-click opens a row, the host opens the link popover (1.1; ⌘O opens the link), clicking away from an open title keeps it.
- [ ] **VoiceOver** reads a row as one element ("Call the bank, to do, has link") with Mark as done and Delete actions.
- [ ] **Delete from the right-click menu or VoiceOver while a new task is open** deletes the row asked for and keeps the new one (review should-fix 7; fixed by reading the code, drive cannot open a context menu).
- [ ] **Increase Contrast**: the grey metadata colour switches to the label colour.

## Milestone 0

### Verified

- [x] `make test`: the `StoreLocation` rules pass
- [x] `make build`, and `make xcbuild` (the generated Xcode project, unsigned)
- [x] `make app` produces an ad-hoc signed bundle whose signature carries `app-sandbox` and `network.client` with the hardened runtime flag, and passes `codesign --verify --deep --strict`
- [x] The bundle launches as a Dock app, creates `~/Library/Containers/dev.amree.doot.mac`, and opens its store inside it
- [x] `make run` starts as a foreground app and writes its store to `.build/dev/`, not the container
- [x] KeyboardShortcuts 3.1.0 compiles in Swift 6 mode, and its resource bundle loads in the sandboxed app

### Still needs a human

- [x] **Reserve the App Store name.** Done 2026-12-11 at the user's request: `dev.amree.doot.mac` registered, app record "Doot: Quick Todo" created, App Apple ID 6845880843.
- [ ] **Real signing.** Every build so far is ad-hoc or unsigned. A build signed by team `X39HY3TPLT` through the Xcode account has not been made, and `Doot-MAS.entitlements` has not been through a signed archive.
- [ ] **`make install`.** Not run by the agent, since it writes to `/Applications`. `make app` and `open` on the result were run instead.
- [ ] **The icon on screen.** The final `Doot.icon` was written by hand (2026-12-11) and checked with `ictool` renders, but has not been opened in Icon Composer or seen in the Dock in the dark, clear and tinted appearances.
- [ ] **Liquid Glass look** of the sidebar and toolbar, on screen.
- [ ] **VoiceOver** reads the sidebar item and the empty state.

## Playbook

Copied from WorkedEnough's `docs/RELEASE.md` (PLAN section 12.1). Bundle
`dev.amree.doot.mac`, team `X39HY3TPLT`, App Apple ID: 6845880843 (created 2026-12-11); was: fill in once the app
record exists. Agents never run `make archive`, `make upload` or `make site`.

### Credentials

- **Signing** uses the Apple ID signed in to Xcode → Settings → Apple Accounts
  (Admin on the team). Xcode makes the certificates and profiles itself via
  `-allowProvisioningUpdates`; nothing is in the repo.
- **Upload** uses the App Store Connect **team** key, role App Manager (the one
  WorkedEnough uses): `.p8` in `~/.appstoreconnect/private_keys/AuthKey_<id>.p8`,
  Key ID and Issuer ID in a 1Password item. The item is named only in the
  untracked `.env.local` (`ASC_OP = op://<vault>/<item id>`, copy
  `.env.local.example`): use the item's ID, since an `op://` path cannot hold
  parentheses. `make upload` reads them with `op` in its recipe shell, so
  1Password must be unlocked. Pass `ASC_KEY_ID=… ASC_ISSUER=…` to skip `op`. `make -n upload`
  only prints the `op` calls; it never runs them.

### Steps

1. Set `CFBundleShortVersionString` in `apps/Doot/Sources/Doot/Resources/Info.plist`
   (the source), the same in `MARKETING_VERSION` in `project.yml`, and a new top
   `## x.y.z` entry in `CHANGELOG.md`; preflight fails if the three differ. Put
   its What's New in [appstore/LISTING.md](appstore/LISTING.md).
   **Commit first**: the build number is `git rev-list --count HEAD`, and App Store
   Connect rejects a build number it has already seen.
2. Optional, local: `make app APP=/tmp/doot-rc/Doot.app && make preflight APP=/tmp/doot-rc/Doot.app`.
   Always give `APP=` a scratch path: plain `make app` deletes and rebuilds
   `apps/Doot/.build/Doot.app`, which may be the copy you are running.
3. `make upload`: strips `com.apple.quarantine` from the sources (ITMS-91109
   otherwise, by email only), archives a team-signed Release build into
   `.build/Doot.xcarchive`, exports a signed `.pkg` to `.build/export` with
   `ExportOptions.plist` (app-store-connect, team X39HY3TPLT), expands it and
   runs `scripts/preflight.sh --store` on the app inside (stops on any ✗), then
   uploads. Preflight looks at the exported app, the one App Store Connect gets:
   the archive's own copy has no team identifier entitlements and no
   `embedded.provisionprofile`; export adds them and re-signs it Apple
   Distribution. `--store` requires all three (seen on WorkedEnough's export).
   `make archive` alone stops before the upload.
4. Wait for processing (~5–15 min), then smoke-test on TestFlight for macOS.
5. In App Store Connect: the version, its text from LISTING.md (What's New on
   every update), the build, screenshots if the UI changed (`make store-shots`).
6. **Submit for Review**: a human click. Agents stop before it.

If `--store` fails on an entitlement beyond the two identifiers, or on the
signer (it expects Apple Distribution or 3rd Party Mac Developer Application
for team X39HY3TPLT), check the export is what you meant before changing
`scripts/preflight.sh` (DECISIONS 2026-12-11).

## App Store release checklist (prepared 2026-12-10)

The local, non-code parts of the first submission (PLAN 12, 12.1). Nothing here has been deployed or sent to App Store Connect.

### Ready locally (files only)

- [x] Listing text within Apple's limits (name 4, subtitle 27, keywords 100, promotional text 139, description 2236 characters): [appstore/LISTING.md](appstore/LISTING.md). The fetch wording matches the M5 decision (M6-EXTRAS, "Decision for the M5 link fetch"): the page's HTML only, no subresources, redirects followed, no cookies, nothing with the setting off; clipboard titles need no network.
- [x] App Review notes in WorkedEnough's six sections (3,138 of 4,000 characters) and a script for the screen recording: [appstore/REVIEW_NOTES.md](appstore/REVIEW_NOTES.md).
- [x] Site in `web/` (`/`, `/privacy`, `/support`, `404.html`, `favicon.png` plus the SVG icon), no scripts, no inline styles, no third-party loads. `_headers` is WorkedEnough's, tightened to `style-src 'self'` and `img-src 'self'`; `wrangler.jsonc` for doot.amree.dev. The App Store buttons read "Coming soon". Reviewed: `docs/reviews/appstore.md`, all must- and should-fix items addressed.
- [x] Screenshots: `docs/appstore/shots.html` renders `?n=1..7` from real window captures in `docs/appstore/src/` (`scripts/store-shots.drive`); `make store-shots` writes `docs/appstore/screenshots/1–7.png`.

### Before submitting (agent work, after M6)

- [ ] **Confirm each unbuilt feature against the build** and fix the words in LISTING.md, REVIEW_NOTES.md (steps marked "(confirm against the build)") and `web/` where they differ:
  - Link titles (M5) **(confirm against the build)**: the fetch is one HTML GET per paste plus its redirects, no subresources, no cookies; zero requests with Fetch Link Titles off. Check with the planned drive request counter and by watching the app's connections (`nettop -p <pid>`) with the switch on and off.
  - Clipboard titles and the "Link on clipboard" hint via the detect API (M5) **(confirm against the build)**: privacy page, "The clipboard".
  - Search `⌘F` over title, note and link (M6) **(confirm against the build)**.
  - One note per task (M6) **(confirm against the build)**.
  - Light / dark / system appearance setting (M6) **(confirm against the build)**.
  - Help > Keyboard Shortcuts `⌘/` (support page) **(confirm against the build)**.
- [x] **Real screenshots**: done 2026-12-10 (Release prep above).
- [ ] Optionally add screenshots to the site once they exist (none on it now).
- [x] Makefile targets `store-shots` and `site` (`npx -y wrangler@4 deploy`), mirroring WorkedEnough's.
- [x] `PrivacyInfo.xcprivacy` (KeyboardShortcuts needs none of its own). Still open: the rest of the security pass (PLAN 12.1, "Reused as is"). `ITSAppUsesNonExemptEncryption = NO` is already in Info.plist.

### Needs the user

- [x] **Name reservation and app record**: App Apple ID 6845880843 ("Doot: Quick Todo").
- [ ] **Real signing**: `make upload` (Playbook) and a TestFlight smoke test.
- [ ] **Deploy the site first**, before the recording and the submission (the notes paste https://doot.amree.dev, and Apple checks the privacy and support URLs): `npx wrangler deploy` from the repo root. The first deploy creates the doot.amree.dev DNS record, so a person runs it. Then check `/`, `/privacy` and `/support` return 200 and register the extensionless URLs with Apple. `support@amree.dev` already routes (WorkedEnough).
- [ ] **App Store Connect**: price Free, all territories; Productivity; age rating 4+; listing text, screenshots, review contact (add a phone number) and notes from LISTING.md and REVIEW_NOTES.md; **App Privacy → Data Not Collected** (web form only).
- [ ] **Screen recording** from REVIEW_NOTES.md, on the signed build; attach it.
- [ ] **Submit for Review** (a human click). After approval, swap the site's "Coming soon" buttons for the App Store link.
