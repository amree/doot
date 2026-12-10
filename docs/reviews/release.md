# Local release prep review

Reviewed `f36facf..3d13a63` on 2026-12-10: the demo seed, `make store-shots` and `make site`, the seven store screenshots, `docs/ICON.md`, `PrivacyInfo.xcprivacy` and `STATUS.md`. `make test` passes at `3d13a63` (422 core tests, 2 app tests).

Counts: 0 must fix, 4 should fix, 5 nits.

## What was checked and holds

- **Screenshots.** All seven opened. Each is 2880 x 1800 with no alpha (`sips`), a size the Mac App Store accepts. No other company's name, logo or host appears: the links are `intranet.example.com`, `shop.example.com` and `doot.amree.dev`. The captions match the app: ⌥Space, "Reschedule a shortcut away", "Inbox for no date, Upcoming for later", "tomorrow, next week, dec 20", "Search titles, notes and links, finished tasks included", "a switch turns that off". The sidebar counts (5, 6, 8) are the same in every shot.
- **Privacy manifest.** Tracking false, no tracking domains, no collected data, and one accessed API: UserDefaults with reason `CA92.1`. That is complete for the shipped code. A grep of the app, DootCore and the KeyboardShortcuts checkout for the required-reason APIs finds only UserDefaults (`@AppStorage`, `UserDefaults.standard`, the package's stored shortcut). There is no file-timestamp, disk-space or active-keyboard call. The one boot-time call (`ProcessInfo.systemUptime`) is in `Debug/Drive.swift`, compiled out of release. KeyboardShortcuts ships no manifest of its own, so the app's entry has to cover it, and does.
- **In both bundles.** The Xcode build has `Contents/Resources/PrivacyInfo.xcprivacy` (picked up from the sources folder). The `make app` bundle in `~/Workspaces/Personal/doot-try`, built at `3d13a63`, has the same file byte for byte; it is sandboxed, and `strings` finds no `--drive`, `--snapshots` or `DOOT_STORE` in it. Not checked: a signed archive.
- **`make site` was not run.** There is no `.wrangler` directory in the repo or in `web/`, and the newest wrangler log on this Mac is from 1 December.
- **Run commands.** `doot-try` is a worktree at `3d13a63`, the same commit as `main`. `make open` there builds the sandboxed app, quits a running Doot and opens the new one, as STATUS says.
- **`docs/ICON.md`** says plainly which Icon Composer labels were confirmed and which are guesses, and leaves the work to a person. Nothing to add.

## Should fix

### 1. The re-sign command flattens the merge
`STATUS.md` ("To ship", step 1)

`git rebase --exec 'git commit --amend --no-edit -S' 445fd24` replays 75 unsigned commits, one of them a merge (`ee04bbb`, the M5 link rules). Without `--rebase-merges` the merge is dropped and its side is replayed in line, which can stop on conflicts. Give the command with `--rebase-merges`. Say also that every hash changes, so the hashes cited in `docs/reviews/*.md` and DECISIONS will no longer resolve, and that `doot-try` must be moved afterwards (the line for that is already there).

### 2. Shot 5 shows the dark box behind the card's title
`docs/appstore/screenshots/5.png` (from `docs/appstore/src/dark-card-link.png`)

In the dark `⌘N` card the title sits in a darker rectangle the full width of the card. DECISIONS (M6) says this box is gone; it is gone from an existing task's card, not from this one. It is the first thing the eye lands on in a store image. Fix the field's background in the new-task card and take the shot again, or use the light capture.

### 3. STATUS does not list the decisions made for the user
`STATUS.md`

DECISIONS has eleven "Decided by Claude overnight, user may revisit" blocks. STATUS mentions one of them (⌥Space). The user's morning summary is where the rest should be offered for a yes or no, in a short list: the fetch identifying itself as Safari with "Doot/1.0"; a task started in the Inbox or Upcoming staying in place; a time on its own not setting a date; "sat" and "sun" not read in a title; the Today count; a capture not being undoable from the main window; `⌘N` in Done adding to the Inbox; text kept when the panel loses the keys.

### 4. Two numbers in STATUS are off
`STATUS.md` ("Tests", "What works")

- "25 drive scripts": `scripts/check` has 24, plus 5 relaunch scripts.
- "undo and redo for everything": a capture from the panel has no undo step, by decision.

## Nits

- Shot 1: the panel is over Doot's own window, under a caption that says "over any app". A capture over a neutral window (a text document) would show the point.
- Shot 4: the headline is 'Type "fri". Done.' and the field shows "next fri"; the popover hangs outside the window and the calendar is the narrow system one. All true to the app; the headline and the picture could agree.
- Shot 6 is titled "Notes and search" and shows no note. Shot 5's card has an empty "Notes" line. One task with a note in either would carry the second half of the caption.
- `Makefile` (`site`): `npx -y wrangler@4 deploy` installs without asking. Fine for a person at a terminal; say in STATUS that the first run downloads wrangler.
- STATUS, "Check by hand", item 8: add "dismiss any 'Doot quit unexpectedly' dialog before running `make check`", since a leftover dialog makes every drive script fail.
