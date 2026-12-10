# Recently Deleted round review

Reviewed `1e2ed0a..e669803` on 2026-12-10: ⌘⌫ in a text field, Recently Deleted (soft delete, the view, the purge, Recover, Delete Immediately, Empty, the sheets, drive's alert steps). The alignment change is `1e2ed0a` itself, the commit before the range; it was looked at too. Run on the debug build at `e669803` with drive scripts of my own under `caffeinate -dims`; the user's own Doot was not touched.

Counts: 1 must fix, 4 should fix, 5 nits.

## What was checked and holds

- **Migration.** A store written by the build at `1e2ed0a` (seeded) opens in this build with every task; a delete made there is still in Recently Deleted after a relaunch ("30 days left"). A failed open is a `fatalError`, never a wipe (`Store.swift`).
- **The purge boundary**, with drive's `now` step: deleted on 10 Dec shows 30 days, 29 on the 11th, "1 day" on 8 Jan, and is gone on 9 Jan. A task deleted on 8 Jan was untouched by that purge. Days are calendar days in the model's calendar (`autoupdatingCurrent`), so a time zone change moves the boundary by at most a day.
- **Recover** of a task that was Done, overdue, linked and noted: back in Today as Done with its date (the link and the note were not read back; they rest on the code and the test below). ⌘Z after Recover puts it back in Recently Deleted and ⇧⌘Z recovers it again. Delete sets only `deletedAt` and Recover clears only it (`ListState.swift:453`, `:480`), and `TodoItemRecordTests` fails if a stored field is missing from the record.
- **Read only.** On a deleted row Space, I, T, D, O, Return, ⌘O, ⌘T, ⇧⌘T, ⇧⌘I, ⇧⌘D and ⇧⌘R change nothing, open no card, no popover and no link. Every command goes through `ListState.targets`, which drops deleted tasks; overdue, the three counts, the Done subtitle and search leave them out; a late link title is not written to a deleted task (the record no longer equals the saved one).
- **⌘⌫ and ⌥⌫ in a field.** ⌘⌫ in a card's title and note, the search field (with a result selected), the date popover's field and the panel deletes no task; the title, the query and the panel's text were read back and had been edited (the note's and the popover's text were not read). ⌥⌫ removed a word in the title and the query and was not tried in the popover or the panel. With one task in Recently Deleted, ⇧⌘⌫ in the search field and in the panel opened no sheet; ⌥⌘⌫ in a field with a deleted row selected was not tried.
- **Search in Recently Deleted** finds only deleted tasks (a live task's word gives no results there); that a search elsewhere leaves deleted tasks out rests on `searchLeavesDeletedOutExceptInRecentlyDeleted`; typing one character at a time keeps the field's focus and text while the Empty button leaves the toolbar.
- **Toolbar** at 660 pt in Recently Deleted: the title, Empty, + and the search button fit, and so do Empty, + and the expanded field.
- **Sheets.** They name the task or the count; Return deletes and Esc cancels (pressed here once each, and in `recently-deleted.drive`). Both sheets looked at in light, the Delete Immediately one in dark. ⌘Z is off while a sheet is up.

## Must fix

### 1. The sheet can delete a task it did not name
`apps/Doot/Sources/Doot/ListModel.swift:243`, `:251`; `packages/DootCore/Sources/DootCore/ListState.swift:492`

`confirmDeleteImmediately` builds the sheet from the selection when it is asked, but the confirm runs `state.deleteImmediately(records())`, which reads the selection again. The menus stay live under the sheet. Reproduced: two tasks in Recently Deleted, ⌫ on "Slack message (acme)", the sheet asks 'Delete "Slack message (acme)" immediately?'. ⌘⌫ (Recover, still enabled) puts Slack back and the selection moves to "acme/api#42 Crash on launch". The sheet still names Slack. Delete: acme/api#42 is gone for good, with the undo history. Someone who meant Recover and pressed ⌘⌫ at the sheet, then Return, loses a task they never saw named.

Empty is worse, because ⌘⌫ outside Recently Deleted is Delete. Reproduced from the Inbox: one task in Recently Deleted, ⇧⌘⌫, the sheet asks "Permanently delete 1 task in Recently Deleted?". ⌘⌫ under the sheet moves the selected live task, "Slack message (acme)", to Recently Deleted. Empty: both are gone for good and the undo history with them. Both runs used drive's key events sent to the sheet, not real presses.

Fix: take the ids when asking and erase exactly those (`deleteImmediately(ids:)`; the same for Empty's set), and turn the Edit, Task and View items off while `Confirm.current` is set. Add a `ListState` test that a selection change between ask and confirm deletes nothing else. Also seen under the sheet: ⌘1 changes the view behind it (the confirm then deletes nothing).

## Should fix

### 1. A clock change purges at once
`apps/Doot/Sources/Doot/ListModel.swift:102`, `:115`

`dayChanged` now purges, and it runs on `NSSystemClockDidChange`, `NSSystemTimeZoneDidChange` and every return to the app, not only at launch and midnight. A clock that jumps ahead (set by hand, a bad sync) deletes everything in Recently Deleted for good the moment it is posted, and clears the undo history. Seen with drive's `now` step, which takes the same path: moving the clock to February emptied the view. Purging only at launch and on `NSCalendarDayChanged` narrows this but does not close it: a clock set ahead also changes the day, and a launch with a wrong clock purges too. Do that much, and record the remaining risk in DECISIONS.

### 2. ⌘F in Recently Deleted says "Search all tasks" and finds only deleted ones
`apps/Doot/Sources/Doot/MainView.swift:902`, `:43`

The scope is a decision, but nothing shows it: the placeholder is "Search all tasks", the title is "Search", and no sidebar row is selected. Searching for a live task from Recently Deleted says no results. Fix: placeholder and title "Search Recently Deleted" while `view == .deleted`, and keep the sidebar row selected.

### 3. The panel's chips do not start at the title
`apps/Doot/Sources/Doot/Capture.swift:365` (commit `1e2ed0a`)

Read by eye off 2x shots, to a few pixels: in the ⌘N card and the open card the title, the note and the first chip all start at x = 565 px. In the panel the title and note start at 349 px and the chips at 289 px, under the circle; only the note was moved there. The commit message and DECISIONS say all three places. Either pad the panel's chips by `titleX` or correct the sentence if the canvas wants them under the circle. The hints are right-aligned in all three, which is not "start at the title" either; that part of the sentence can go.

### 4. The purge clears the undo history for unrelated work
`packages/DootCore/Sources/DootCore/ListState.swift:504`, `:515`

Seen: a task marked done and another deleted the same day, then the day changed and a 30-day-old task was purged: both "Undo Mark as Done" and "Undo Delete Task" were gone. With a steady trickle of deletes that is every morning's first return to the app. An `.update` of a missing id already does nothing (`ListModel.swift:273`); the other step kinds were not checked, and DECISIONS chose the clear on purpose. Suggested: `purge` without `clearsUndo` once each step kind is shown to be harmless on a missing task, keeping the clear for the two confirmed deletes.

## `capture.drive`

Not reproduced at `e669803`: 0 failures in 16 runs. Ten alone, four started while another drive script of mine was already running, and two inside full `make check` runs (both passed: 455 core tests, 2 app tests, 28 scripts and 5 relaunch scripts). No new crash report.

"expect capture …, found none" means the panel was closed at that step (`Drive.swift:490` reads the text only while it is open). The panel hides when it stops being key (`Capture.swift:283`), so something took the keys for a moment. What did is unknown: a second drive run beside it did not do it here (4 of 4 passed, though how long they overlapped was not logged), and the failing log was not kept. Nothing to change in the script.

## Bare ⌫ in Recently Deleted: recommendation

Keep it, once must-fix 1 is in. What was run: ⌫ then Return is two keys to a permanent delete that also clears the undo history, and ⌘⌫ and ⌫, the same command everywhere else, are opposites here. But the first key only asks, the second is a different key on a sheet that names the task, and the habit that carries over by reflex, ⌘⌫, lands on Recover, the safe side. A ⌫ that did nothing in a list would read as broken, and leaving ⌥⌘⌫ as the only way to delete one task hides it. If the user wants no two-key path at all, make Cancel the default of the Delete Immediately sheet when it was opened by bare ⌫ and keep Return on the button for ⌥⌘⌫, the menu and Empty, which are deliberate. This was judged against Finder's and Notes' behaviour as RESEARCH records it, not against the HIG text, which was not fetched.

## Unverified

- **The sheet's window.** ⇧⌘⌫ works from any view, and `Confirm.ask` falls back to `NSApp.mainWindow` or an app-modal alert when the main window is not visible yet (`openWindow` has only just been called). With the main window closed and Settings or Keyboard Shortcuts open, the sheet may land on that window. Drive sends keys to the closed window, so this could not be run.
- **The launch purge.** Drive returns before `ListModel.main.dayChanged()` in `App.swift:52`, so the purge at a real launch was not exercised; the day-change path was.
- **Input methods.** `textFieldTookDelete` sends `deleteToBeginningOfLine:` straight to the text view, past the input context; with marked text this was not tried.
- No mutants were built this round. `make snapshots` was rendered and frames 17 and 18 (Recently Deleted, and empty) looked at; the canvas was not opened, so whether its capture frames put the chips under the circle (should-fix 3) is open.

## Nits

- An older build on this store: run at `1e2ed0a` after a delete here, the deleted task was live again in the Inbox, and back in this build Recently Deleted was empty. Nothing is lost, but deletes come back. STATUS warns against it; add what happens.
- `RecentlyDeleted.swift:16`: a `deletedAt` after "now" (the clock moved back) shows "89 days". Clamp to 30.
- A task deleted at 23:59 is purged 29 days and a minute later, under "Deleted after 30 days". Purge when more than 30 days have gone, or say "within 30 days".
- A deleted row's link is still drawn as a button with "Open link (⌘O)" help and does nothing (`MainView.swift:491`). Draw it as text, as the days left are.
- `App.swift:64`: the monitor takes ⌘⌫ in every editable text view, the shortcut recorder in Settings included; say so in the comment or skip the recorder.

## Re-review

`5958ceb`, `cd2bb29`, `f2bfd32`, on the debug build at `f2bfd32`, the same day. Narrow: the must-fix sequences, the purge triggers and its undo, the store shots. No must-fix remains.

- **Must-fix 1 is fixed**, both sequences re-run with drive key events. Delete Immediately: the sheet names "Slack message (acme)"; ⌘⌫, ⌘Z, ⌘1 and ⌘N under it change nothing (view, counts and selection as before); Delete removes Slack only, and "acme/api#42 Crash on launch" is still in Recently Deleted. Empty from the Inbox: the sheet names 2 tasks; ⌘⌫, ⌫ and ⌘2 under it change nothing; Empty removes those 2 and no live task. The sheet now holds its ids in `ListState.pending`, every command returns early while it is set, and the menu items are off.
- **The purge keeps unrelated undo.** Two tasks deleted, the clock moved 30 days on: both stay, because "Undo Delete Task" still names them. After a Delete Immediately (which clears the history) and a new "Mark as Done", the next day's purge removed the expired task and "Undo Mark as Done" was still there.
- **Purge triggers: read, not run.** Only `NSCalendarDayChanged` and launch call `purgeIfNewDay` (`ListModel.swift:107`, `App.swift:52`); the clock, time zone and activation notifications only refresh the views, and `RecentlyDeleted.purgeDue` allows one purge per calendar day later than the last (tested). My activation probe did not count: Doot never came back to the front in it. The remaining risk, a clock set ahead across a day, is recorded in DECISIONS as asked.
- **Store shots.** All seven are 2880 x 1800, no alpha. Shots 1 to 6 show Recently Deleted under Done with no badge, the counts are 5, 6 and 8 in each, and shot 1's chip now starts at the title's text (should-fix 3). Shot 7 is the Settings window, unchanged.
