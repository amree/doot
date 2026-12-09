# Release

Doot is not released. This file tracks what is built, what a person still has to check, and (from M8) the playbook for shipping to the Mac App Store.

## Where things stand (2026-12-10)

| Milestone (PLAN section 13) | Status |
|---|---|
| 0. Project setup | Done. A sandboxed placeholder app launches; `make test` passes. |
| 1. `TodoItem`, Inbox list, add, edit, Done, delete with Undo | Done. Keyboard flow checked with `make drive`. |
| 2. Statuses, dates, the time views | Next |
| 3 to 8 | Not started |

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
- [ ] **Redo with `⇧⌘Z`.** Drive could not trigger it, with or without the menu-refresh monitor; check that it redoes a delete and a Mark as Done.
- [ ] **Menus opened with the mouse** show the right enabled state and "Undo Delete Task"-style names.
- [ ] **Tasks survive a relaunch of the sandboxed build** (`make open`, add a task, quit, reopen). Only the unsandboxed debug build was checked, on a scratch store.
- [ ] **Clicking**: the status circle toggles Done, double-click opens a row, the host opens the link, clicking away from an open title keeps it.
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

- [ ] **Reserve the App Store name.** Register `dev.amree.doot.mac` and create the app record in App Store Connect; put the App Apple ID here. Agents do not touch App Store Connect.
- [ ] **Real signing.** Every build so far is ad-hoc or unsigned. A build signed by team `X39HY3TPLT` through the Xcode account has not been made, and `Doot-MAS.entitlements` has not been through a signed archive.
- [ ] **`make install`.** Not run by the agent, since it writes to `/Applications`. `make app` and `open` on the result were run instead.
- [ ] **Placeholder icon.** `Doot.icon` was written by hand and compiles, but has not been opened in Icon Composer or checked in the Dock in the dark, clear and tinted appearances. The real icon is M7.
- [ ] **Liquid Glass look** of the sidebar and toolbar, on screen.
- [ ] **VoiceOver** reads the sidebar item and the empty state.

## Playbook

Arrives in M8, copied from WorkedEnough's `docs/RELEASE.md` (PLAN section 12.1). `make archive` and `make upload` do not exist yet.
