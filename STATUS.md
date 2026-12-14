# Doot: status (2026-12-11)

v1 (milestones 0 to 6) is built. The local parts of M7 (icon) and M8 (App Store prep) are done, and the release tooling is in: `make preflight`, `make archive`, `make upload` (2026-12-11). Version 1.0.0, [CHANGELOG.md](CHANGELOG.md). Nothing has been signed with the team, deployed or sent to Apple.

## What works

- **Capture from anywhere**: ⌥Space (configurable) opens a glass panel over any app; Return saves, ⇧Return saves and keeps it open, Esc discards; closing the window keeps Doot running.
- **Dates in plain words**: "fri", "tomorrow", "next week", "dec 20" become the due date, shown as a removable chip; the date popover (⌘D; ⇧⌘D before 1.1) has presets, a typed date and a calendar.
- **Links**: paste a link to get the page's title (from the clipboard, or one HTML-only fetch from the link's own site; local addresses are never fetched); a link chip, ⌘O opens it; a switch turns fetching off.
- **Views**: Inbox (not yet sorted), Today (In progress, Overdue with Reschedule, Today), Upcoming (this week to later), Anytime (sorted, no date), Done, All (every open task); each open task lives in exactly one of Inbox, Today, Upcoming and Anytime, with sidebar counts; ⇧⌘M moves between the Inbox and Anytime; ⌘1 to ⌘7, ⌘0. (Anytime and All are 1.1, built 2026-12-14; 1.0.0 in review has Inbox, Today, Upcoming, Done.)
- **Recently Deleted** (⌘7; ⌘5 in 1.0.0): a deleted task waits 30 days with every field, its days left on the row; ⌘⌫ there recovers it, ⌫ or ⌥⌘⌫ deletes it for good and ⇧⌘⌫ empties the view, each after a confirmation.
- **Tasks**: three statuses (⌥⌘3 done, ⌥⌘2 in progress, S for the status popover; ⌘K, ⇧⌘K in 1.0), one plain-text note, open as a card (Return), undo and redo for every main-window change.
- **Search** (⌘F) over titles, notes and links, finished tasks included.
- **Mac basics**: every command in the menu bar, a shortcuts window (⌘/), Settings (shortcut, Launch at Login, Fetch Link Titles, Light / Dark / System), sandboxed, local only, no account.

## Run it

```sh
cd ~/Workspaces/Personal/doot-try && make open   # build the sandboxed app and launch it (quits a running Doot first)
make install                                     # same, copied to /Applications
```

`doot-try` is a git worktree with a detached HEAD, moved to tonight's last commit. After later commits, update it with `git -C ~/Workspaces/Personal/doot-try checkout --detach main`. Don't open a pre-M6 build on a store that has notes in it. Nor a build from before Recently Deleted (c92ff4e and older) on a store this build has opened: nothing is lost, but deleted tasks come back live there and stay live. Move `doot-try` to the new commit first.

## Tests

598 core tests (DootCore, Swift Testing) and 2 app tests pass (`make test`, 2026-12-14, with 1.1's Anytime and All). `make check` passes: those tests plus 29 drive scripts plus 5 relaunch scripts, for focus, key routing, the panel and menus. `make xcbuild` builds. Store screenshots: `docs/appstore/screenshots/1–7.png`.

## Still needs a human

**To ship (in order)**
1. [x] Release tooling: `make preflight` passes on `make app APP=<scratch>`'s output (agents never build the default bundle you run); `make archive` (`preflight --store` on the app inside the exported .pkg) and `make upload` added from WorkedEnough, not run. Playbook in [docs/RELEASE.md](docs/RELEASE.md).
2. [ ] The final layered `Doot.icon` is in (2026-12-11, written as files, see [docs/ICON.md](docs/ICON.md)); check it in the Dock (light, dark, clear, tinted) and the half-filled left bead stays (user decision, 2026-12-11).
3. [x] Name reserved 2026-12-11: bundle ID `dev.amree.doot.mac` registered, app record "Doot: Quick Todo" created (App Apple ID 6845880843; "Doot" alone was taken).
4. [ ] `make upload`: build 163 uploaded 2026-12-11 (`preflight --store` passed, delivery 818adcf5). Left: the TestFlight smoke test once App Store Connect has processed it.
5. [x] `make site`: deployed 2026-12-11 (version 3fe879f2). `/`, `/privacy`, `/support`, `/shortcuts` return 200, unknown paths 404, CSP + HSTS live, no cookies, the support address is not rewritten by Cloudflare.
6. [ ] App Store Connect, filled 2026-12-11: App Information, age rating 4+, App Privacy published (Data Not Collected), listing, 7 screenshots, build 163, review notes and contact, Free in 175 regions. China mainland compliance answered No to both (Security Assessment, AIGC). **Submitted for review 2026-12-11 15:12** (Waiting for Review, automatic release on approval; no screen recording, the notes leave its paragraph out).

**Check by hand in the sandboxed build**
7. [ ] The hotkey pressed from another app (also over full screen and on another Space); decide on ⌥Space and the ⌃⌥Space clash; a recorded shortcut works.
8. [ ] Real key presses: the M1 and M2 shortcuts, ⌘F ↓ Esc, Tab and ⇧Tab into the note, ⇧⌘↩, Esc in a card, ⌘Z while typing in a card or the panel (no crash).
9. [ ] The clipboard: no privacy alert for the "Link on clipboard" hint; which browsers give a title on paste; ⌘V doesn't read dates; typed dates do (autocorrect, dictation, input methods).
10. [ ] A real link fetch: the title arrives; `nettop` shows one host chain per paste and nothing when the switch is off; `nas.local` makes no request.
11. [ ] App lifecycle: Launch at Login in the signed build, tasks survive a relaunch, launching with the window closed, a real midnight or wake, a Sunday week start, a time zone change.
12. [ ] The mouse: the right-click menu, the chips, the popover and calendar arrows, the search field, the Settings switches.

**Recently Deleted, ⌘⌫ in a card, note alignment** (docs/RELEASE.md, the 2026-12-10 user requests)
15. [ ] Real key presses for Recently Deleted and its sheets, ⌘⌫ in a card and the search field; open your real store with this build.
16. [x] Store screenshots 1–7 re-taken with the Recently Deleted sidebar row (and the panel's chips at the title); look at them once more before uploading.

**1.1: Anytime and All** (built 2026-12-14, not released; docs/RELEASE.md has the list)
17. [ ] `make check`, `make snapshots`, then ⇧⌘M and drag onto Inbox / Anytime by hand, on a copy of your real store. Don't go back to a 1.0 build on a store 1.1 has opened: Anytime tasks would likely return to the Inbox.

**Look and accessibility**
13. [ ] Liquid Glass (panel, popover, sidebar, toolbar) in light and dark, with Reduce Transparency and Increase Contrast; the completion animation and Reduce Motion; the new spacing in Upcoming.
14. [ ] VoiceOver: rows, the chips, the panel, search counts, announcements.

The full lists, by milestone: [docs/RELEASE.md](docs/RELEASE.md).

## Next release steps

Final icon, `make upload` to TestFlight, the App Store Connect metadata (What's New in docs/appstore/LISTING.md, if the first version offers it) and recording, then Submit for Review. For this and every update, follow the Playbook in [docs/RELEASE.md](docs/RELEASE.md).

## Left open after the final review (docs/reviews/release.md)
- The dark ⌘N card still draws a darker box behind the title (it shows in store shot 5). Fix it, then re-run `make store-shots`.
- Decisions made for you overnight: grep `docs/DECISIONS.md` for "decided by Claude overnight" (the newest: the 2026-12-10 user requests, Recently Deleted keys, its sheets and search scope; before them ↓/↑ between title and note with a "↓ Note" hint, the narrow-window search button at 520 pt of list, the 660 pt minimum window) and confirm or change each one.
