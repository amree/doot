# User-report fix round 1 review

Reviewed `766eeab..9ce311e` on 2026-12-10: the narrow-window toolbar (`SearchToolbar`, the window and list minimums, `hintsByWidth`), `↓` / `↑` between a title and its note (`DraftKeys`, the "↓ Note" hint), the card title's box and the re-taken store shots, and Drive's `size` step and 900 x 600 start. Run on the debug build with drive scripts of my own, under `caffeinate -dims`; the user's own Doot was running throughout and was not touched.

Counts: 0 must fix, 5 should fix, 3 nits.

## What was checked and holds

- **`↓` never takes the list's keys.** It reaches `DraftKeys` only from a title field's own delegate. With a card open, `↓` goes to the note and `↑` comes back, in an open task, the ⌘N card, a search result's card and the panel; after Esc the list's `J` moves the selection as before. With the date popover open over a card (`⇧⌘D`), `↓` moves the popover's presets, Esc gives the title back, and the next `↓` goes to the note.
- **Note edges.** Empty note: `↓` in, `↑` out. A note whose first line is blank: `↑` from line 2 stays in the note, the next leaves. A first paragraph wrapped over two lines with a second paragraph under it: `↑` from the last line takes three presses to reach the title, one per drawn line. `⇧↓`, `⌘↓`, `⌘↑` stay in the field (other selectors).
- **Toolbar** at 660 (the minimum; `size 400 560` clamps to it), 739, 741 and 900 pt with the sidebar, and at 660 and 900 with it hidden (1400 not looked at): + and the search item are trailing at every width, no overflow chevron, nothing over the title or subtitle. The switch is at 740 pt of window with the default sidebar (739: button; 741: field). ⌘F in a narrow window expands and focuses; `↓` to the results keeps the field with its words; Esc in the results collapses it; hiding and showing the sidebar, or changing the appearance, with focus in the results leaves focus in the results; showing the sidebar with the ⌘F'd empty field focused keeps the field and its focus.
- **No ⌘Z crash from the collapsed field.** The field is destroyed after typing in a narrow window, the shape of the M6 crash. ⌘Z and ⇧⌘Z after a collapse (Esc from the results, Esc in the field) do nothing and do not crash. The two `Doot-2026-12-10-13*.ips` reports on this Mac are the M6 crash, from 13:00 and 13:06, before its fix (`dbcc9b8`, 13:14) and before this range.
- **Chips.** With a date chip and a link chip, `↓` and `↑` move between the title and the note in the ⌘N card and the panel; both chips stay, and the footer changes with the focus.
- **Footers.** The panel (640 pt) still shows all five hints with a link chip and a date; "Added: …" sits beside three. The ⌘N card at the minimum width shows Save, Note and Esc on one line.
- **`make snapshots`** rendered; the search and card-with-note frames show + and the field apart, no overlap. No frame was compared with the canvas: the canvas has no narrow-window frame, and PLAN 8.5 already records that its toolbar predates the search field.
- **Store shots.** All seven are 2880 x 1800, no alpha. Shot 5 has no box behind the title, and its footer shows "↓ Note".

## Should fix

### 1. `↓` into a long note leaves the cursor out of sight
`apps/Doot/Sources/Doot/MainView.swift:593`, `apps/Doot/Sources/Doot/Capture.swift:188`

`setSelectedRange(0)` does not scroll. Reproduced: a note of eight lines (the area shows six, scrolled to the end), ⇧Tab, `↓`. The note still shows lines 3 to 8 and the cursor is on line 1, above the visible part. Fix: `scrollRangeToVisible(selectedRange())` after setting the range, in both places.

### 2. A query of only spaces leaves the field stuck open in a narrow window
`packages/DootCore/Sources/DootCore/Search.swift:84`, `apps/Doot/Sources/Doot/MainView.swift:74`

Both test `query.isEmpty`, but a search exists only when the query has words (`ListState.isSearching`). Reproduced at 660 pt: ⌘F, Space, `↓`. Focus goes to the list, the field stays expanded holding a space, and Esc in the list does nothing because no search is on. It stays until the field is focused again. Fix: use `Search.words(query).isEmpty` in `showsField` and in `endEditing` (and clear the query there); add the case to `SearchToolbarTests`.

### 3. The three width limits do not add up
`apps/Doot/Sources/Doot/MainView.swift:10`, `:33`, `:38`

Sidebar up to 280, list at least 440, window at least 660: 280 + 440 = 720. At the minimum window a sidebar dragged past 220 leaves the list a column of under 440 with a frame that insists on 440, so up to 60 pt of each row (the due text) is cut off or under the edge. Not run: it needs a drag, and RELEASE already lists it for a person. The arithmetic is certain; which way it breaks is not. Fix: `minWindowWidth = 720`, or cap the sidebar at 220.

### 4. `search-widths.drive` passes with the collapse removed
`scripts/check/search-widths.drive`

Its only width-dependent checks are `expect focus search`, true at every width with or without the button. Nothing asserts that the field is collapsed at 660, shown at 900, or shown again with the sidebar hidden, and nothing asserts the window's real width after `size 400 560`. `SearchToolbarTests` covers the rule, not that the toolbar uses it. (Read from the script; no mutant was built.) Fix: print whether the window holds an `NSSearchField` in the drive dump and add an `expect` for it at each width.

### 5. The one-off `swift test` failure is most likely the timing test
`packages/DootCore/Tests/DootCoreTests/SearchTests.swift:112`

`tenThousandTasksQuickly` expects under 50 ms. Idle: 10 of 10 core runs pass (and 5 of 5 app runs). With every core busy (20 `yes` processes on 10 cores): 9 of 15 fail, all on this line, at 60 to 93 ms. Not tried beside a build or a drive run, the likelier load overnight. The builder's failing output was not kept, so the match is by elimination: no other test here reads a clock. It predates this range. Fix: a bound that only catches a wrong algorithm (500 ms), since "best of three" does not help when all three are slow.

## The flaky drive script

`scripts/check/capture-over-card.drive` did not fail at `9ce311e`: 0 failures in 27 runs. Ten alone, eight straight after `capture-other-app.drive` (the script before it, which brings Finder forward and puts the old frontmost app back as it exits), three inside full `make check` runs (all three passed, 26 scripts and 5 relaunch scripts each), and six with every core busy. No new crash report appeared in `~/Library/Logs/DiagnosticReports`.

No cause found, so nothing to fix in the script. RELEASE first records the failure at `7291fb2`; it may have come from a build between `e319061` and `f692c13`, while the search field's focus code was still changing, but the failing log was not kept, so that is a guess. `make check` overwrites `.build/check.log` on every script: if it fails again, keep that file, since its last dump names the step, `frontmost=` and `responder=`.

## Unverified

- **A field focused by a click, then the window narrowed.** `searchActive` is set only by ⌘F (`MainView.swift:112`). In a wide window a click focuses the field with `searchActive` false; dragging the window under 740 pt, or showing the sidebar, then makes `showsField` false and removes the field while it has the keys. Drive cannot click. If it happens, set `searchActive` when the field becomes first responder.
- **Input methods.** Neither delegate checks `hasMarkedText()` before acting on `moveDown:` or `moveUp:` (`DraftViews.swift:148`, `:330`). The system input methods take the arrows themselves while composing, so this is probably fine; no input method could be driven here. A guard is one line in each.

## Nits

- `DraftViews.swift:341`: with the cursor at the drawn end of a wrapped first line (⌘→), the first `↑` stays in the note (seen) and it takes a second to leave. The index there belongs to the second line.
- Hiding the sidebar at 660 pt while a query is typed leaves the field at 150 pt although the list is now 660 wide; an empty field in the same window is 220. The toolbar does not measure the item again.
- `docs/RELEASE.md:35` lists the drive flake but not the `swift test` failure; add finding 5 there once it is fixed.
