# Doot

A minimal todo app for the Mac: press a hotkey in any app, type or paste a task, and it lands in a list sorted by when it is due.

**[Website](https://doot.amree.dev)** · Mac App Store (coming soon) · [Shortcuts](https://doot.amree.dev/shortcuts) · [Privacy](https://doot.amree.dev/privacy) · [Support](https://doot.amree.dev/support)

Doot is local only. There is no account, no server, no sync and no analytics; your tasks stay in a store on your Mac.

<img src="docs/appstore/screenshots/1.png" width="800" alt="Doot's main window">

## Requirements

- macOS 27 or later
- Xcode 27 to build from source

## Install

Doot is coming to the Mac App Store, but it is not available there yet. Meanwhile, see [doot.amree.dev](https://doot.amree.dev), or [build from source](#build-from-source).

On first launch the window opens on Today. `⌥Space` opens the capture panel from any app; you can change the shortcut in Settings.

## Using it

- **Capture panel:** `⌥Space` opens a small panel over whatever you are doing. Under the title, pills for status, date and link (as in Linear's new issue) show what the task will get; click one to set it, or `⌃L` for the link. Return saves, `⇧Return` saves and keeps the panel open for the next task, Esc discards. `↓` moves from the title to the task's note. Closing the main window keeps Doot running, so the shortcut still works.
- **Dates in plain words:** "fri", "tomorrow", "next week" or "dec 20" in the title become the due date, shown as a chip you can remove. `⌘D` (or `D` on the list) opens the date popover with presets, a typed date and a calendar.
- **Links:** links to GitHub, Basecamp, Google Docs, Sheets and Slides, Linear and Slack show the service's icon (bundled, never downloaded). Paste a link and the task gets the page's title, from the clipboard or a fetch of the page. `⌘O` opens a task's link; `⌘L` (or a click on the link chip or the row's host) edits it in a small popover, which can also offer the page's title.
- **Views:** Inbox (`⌘1`), Today (`⌘2`), Upcoming (`⌘3`), Anytime (`⌘4`), Done (`⌘5`) and All (`⌘6`), with counts in the sidebar. New tasks land in the Inbox until you sort them; every open task lives in exactly one of Inbox, Today, Upcoming and Anytime, and All shows them together. Today has In progress and Overdue sections; Upcoming runs from this week to later. In Anytime and All a task more than a week old shows its age ("3w").
- **Your own order:** drag tasks within a list (or `⌥⌘↑` `⌥⌘↓`) to put them in the order you want; dated lists keep their dates and order the tasks within each day.
- **Sorting the Inbox:** `⇧⌘M` moves the selected tasks to Anytime (undated, sorted) and back; dragging rows onto Inbox or Anytime in the sidebar does the same. Giving a task a date sorts it too.
- **Plan for Today:** `⌘T` (or T on the list) puts a task in Today without giving it a deadline, as Things' "When: Today"; it stays there until done, and `⌘T` again takes it off. A due date is still set with `⌘D`.
- **Statuses:** Todo, In progress and Done. On the list, Space marks a task done and S opens the status picker (1, 2, 3); from the menu `⌥⌘1`, `⌥⌘2`, `⌥⌘3` set Todo, In progress, Done. Return opens a task as a card with its note.
- **Linear's keys:** `⌘K` and `/` search, `C` adds a task, `G` then `I`, `E` or `X` go to Inbox, All or Recently Deleted, `?` shows every shortcut, `⌘C` copies the selected tasks, `⇧⌘D` clears a date.
- **Search:** `⌘F` searches titles, notes and links, finished tasks included.
- **Recently Deleted:** `⌘7`. A deleted task waits here for 30 days, with its days left on the row. Recover (`⌘⌫`) brings it back; Delete Immediately (`⌫`) and Empty Recently Deleted (`⇧⌘⌫`) ask first and can't be undone.
- **Settings:** `⌘,`
  - Capture shortcut: record any shortcut in place of `⌥Space`.
  - Launch at Login.
  - Fetch Link Titles: off means no network request is ever made for a link.
  - Show Count on Dock Icon: the Dock icon shows Today's count (on by default).
  - Alert About Tasks Due Today: one notification a day, when you first open your Mac (off by default; Doot has to be running).
  - Appearance: Light, Dark or System.
- **Keyboard Shortcuts:** `⌘/` opens a window listing every shortcut. Every command is also in the menu bar, and undo and redo cover every change in the main window except a permanent delete.

Doot is a personal todo list for one Mac: no projects, tags, repeating tasks or timed reminders.

## Build from source

You need Xcode 27; [XcodeGen](https://github.com/yonaskolb/XcodeGen) only for the Xcode project used by the release targets.

```sh
git clone https://github.com/amree/doot.git
cd doot
make open     # build the sandboxed app and launch it
make install  # copy the app to /Applications and relaunch
make test     # core tests, then the app's tests
make check    # the tests plus the drive scripts (focus, keys, the panel, menus)
make clean    # remove build output
```

Tip: `make run` starts a debug build on a throwaway store (it sets `DOOT_STORE`), so your real tasks are untouched.

### Releasing

`make preflight` runs the release checks on a built app, `make archive` builds a signed Mac App Store package, and `make upload` sends it to App Store Connect. Signing uses your team in Xcode; the App Store Connect API key's IDs are read from 1Password with `op`, the item set in an untracked `.env.local` (see `.env.local.example`), or from `ASC_KEY_ID` and `ASC_ISSUER`. `make site` deploys the website, doot.amree.dev. The full playbook is in [docs/RELEASE.md](docs/RELEASE.md).

## How it works

- Tasks are stored with SwiftData in the app's sandbox container, at `~/Library/Containers/dev.amree.doot.mac/Data/Library/Application Support/Doot/Doot.store`.
- A due date is a calendar day, not a moment in time, so a task due Friday stays due Friday in any time zone.
- A link's title comes from the clipboard when the browser provides one; otherwise Doot makes one request for the page's HTML only (no cookies, no images, cut off at `</head>`). In a task's link popover (⌘L) a page is fetched only when you paste a link into its field (⌘V, Edit > Paste, right-click or a drop) or press Get Page Title; never when you open it, type, undo or dictate. A link set through a new task's link pill on an empty title takes the site's name and fetches the page's title, as a typed link followed by a space does. Local network addresses are never fetched, and the Fetch Link Titles switch turns fetching off.
- Deleted tasks are purged once they are 30 days old, checked at launch and when the day changes.
- The rules (views, dates, the capture draft, link titles, undo) live in the `DootCore` package as plain types with unit tests; the app layer is SwiftUI, SwiftData and the capture panel.

## Limitations

- Mac only: no sync, no iPhone app.
- Due dates are days only: no times and no timed reminders, only the optional daily alert.
- Date phrases are English only.
- The title fetch skips pages it can't trust: a login page, an error page or a non-2xx response falls back to the link's site name, and so do some real titles that look like a product's sign-in page (such as "Slack: channel naming").

## Docs

For contributors: [CLAUDE.md](CLAUDE.md), [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md), [docs/PLAN.md](docs/PLAN.md) and [docs/DECISIONS.md](docs/DECISIONS.md).
