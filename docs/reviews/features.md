# Feature round review

Reviewed `8db8224..f1fd198` on 2026-12-10, from an export of `f1fd198` in the scratchpad (line numbers are there). Spec: M6-EXTRAS items 1 to 5. `swift test` passes in both packages (300 core tests, 2 app tests). "Drive" means a script with `expect` steps on the built export, with the keys going to the key window (the main window, or the panel while it is open).

Counts: 0 must fix, 4 should fix, 4 nits.

## Answers

- **One implementation for the panel and `⌘N`?** Yes, with one fork (should-fix 1). Both draw `DraftField`, `DraftChips` and `DraftHints` from `DraftViews.swift` over one `CaptureDraft`; the old `CaptureField` is deleted and the tint moved into the shared field. Return goes through `CaptureDraft.save` in both, and the card's Esc through `CaptureDraft.discard`. `draft-both.drive` and `new-task-date.drive` pass.
- **Spacing against the HIG.** Fine. Rows are 32 pt (measured 64 px at 2x), above the 28 pt default and the 20 pt minimum; type sizes are unchanged; the selection is inset 20 pt and lines up with the toolbar title; headers have 20 pt above and 6 pt under. Looked at Upcoming, the new card, an existing card and a 33-row Inbox in light.
- **"Return follows the task".** It works as recorded (drive: `⌘N` in Today, "pay rent next week", Return ends in Upcoming on the row; `⌘Z` removes it, `⇧⌘Z` brings it back; `⇧Return` stays in the view). Whether it is the right choice is should-fix 3.
- **P in place, undo restoring place.** Drive: in the Inbox `P` then `P` toggles the same row and the counts stay 3 4 10; Space, Space, `⌘Z` on a started task in Today leaves it Done in Today (the M4.5 bug). Esc on a new card with a removed chip, then `⌘Z`, reopens it with the text and no chip.
- **Refactor findings.** `ListState` is `@MainActor` and holds the draft; tests were added for the four missed mutants (per DECISIONS; not re-run here); the row label and due-text rule are in core; undo carries the whole draft; the app test target fails if a `TodoItem` field is missing from `TaskRecord` (it passes).
- **The Upcoming oracle** no longer calls `ViewRules.range` for the section.
- **Mutations.** 19 one-line changes to the new logic: 14 caught, 2 equivalent (nit 2), 3 missed (should-fix 2).

## Should fix

### 1. `⇧Return` takes two different paths
`apps/Doot/Sources/Doot/MainView.swift:524`; `Capture.swift` (`save(keepOpen:)`)

The panel calls `draft.save(keepOpen: true)`. The card calls `model.newTask()`, which closes the card and opens a fresh draft. Today the result is the same. M5 puts two rules on exactly this key (⇧↩ keeps the date chip for the next task; a brief "Added: …" line), and `⌘↩` becomes a save alias; each would have to be written twice, which is what the user rule forbids.

Fix: give `ListState` a "save and add another" that takes the draft's own `save(keepOpen: true)` decision, so what carries over to the next draft is decided once, in `CaptureDraft`.

### 2. Three rule changes that no test catches
`packages/DootCore/Tests/DootCoreTests/ListStateTests.swift`

- `ListState.swift:212`: following the task when `follow` is false. DECISIONS says closing the card any other way does not move the window; no test says so.
- `ListState.swift:145`: an open new card keeping the old "today" after the day changes.
- `ListState.swift:192-194`: `pasteIntoDraft` treating the paste as typed text. `CaptureDraft.paste` is tested; its use from the card is not.

### 3. Return moves the window; P and Space now keep the row
DECISIONS, "The window follows a new task to its view" (decided by Claude, user may revisit)

The same round made started rows stay in place so the list does not shift under the keys. A new task with a typed date does the opposite: "call bank fri" in the Inbox takes the window to Upcoming, and the next thing typed is in another list. M6-EXTRAS item 3 offered both ("the selection follows it to that view, or the task shows briefly as the undo rule does; pick and record").

The other option fits the rest of the round: keep the new row where it was typed, grey with its date, until the view changes (the `keptInPlace` set already does this for started rows). The user should choose; either way it is one rule.

### 4. A paste is recognised only as the `⌘V` key press (code read)
`apps/Doot/Sources/Doot/DraftViews.swift:78-89`

The field treats a change as a paste when the current event is a `⌘V` key-down. Edit > Paste chosen with the mouse, a right-click Paste and a drop arrive as other events and are read for dates, against PLAN 6. DECISIONS notes the right-click case; in the main window Edit > Paste is Doot's own menu item, so it is now easy to reach.

Fix (not tried): have the field's delegate mark any single change that inserts more than one character as pasted (`textView(_:shouldChangeTextIn:replacementString:)`), whatever the event.

## Nits

- A task started and then finished in the Inbox stays there, Done, until the view changes; after that it is under In progress in Today and gone from the Inbox (drive). It follows from the two "kept" sets, but a Done row is otherwise the one thing that never moves before midnight.
- `packages/DootCore/Sources/DootCore/DateRules.swift:111-115`: the `view != .done` guard and the `.day` case each cover the other (only Done has day sections), so removing either changes nothing. Keep one.
- `DateRules.swift:130`: "1d late" is read as "1 days late".
- `MainView.swift` (`FieldRef.focus`): focus is retried up to 20 times at 50 ms. It works in drive; if the field is not in a window after a second it gives up silently.
