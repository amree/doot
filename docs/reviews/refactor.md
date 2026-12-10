# Test refactor review

Reviewed `620614c..4c141c5` (7 commits) on 2026-12-10, from an export of `4c141c5` in the scratchpad, so later commits did not interfere. Line numbers are at `4c141c5`.

Counts: 0 must fix, 4 should fix, 5 nits.

## Answers

- **Behaviour changed?** No regression found. Every `ListState` command was read against the `ListModel` it replaced (`620614c^`): the same guards, the same order of writes, the same undo registrations, the same selection rules. Day change is the same three lines (same-day guard, clear the kept set, repair the selection), and `CaptureDraft` still reads "today" at each edit. Two small differences, both improvements: nits 1 and 2.
- **Undo inverses.** `perform` runs a step's parts last first and each part registers its own inverse, as the `UndoManager` group did. Drive on the built `4c141c5`: a two-part step (edit a title in a card, `⇧⌘T`, so the card closes and the row leaves) undoes and redoes through the real `⌘Z` and `⇧⌘Z` with the right title, date, view and "Undo Set Date" each time.
- **Are the tests real?** Yes. 47 one-line mutations of `ListState`, the drafts, the keys, the popover state and `MenuState`, each followed by `swift test`: 42 caught, 1 equivalent (nit 3), 4 missed (should-fix 3). The harness drives `ListState` by key name with its own undo and redo stacks and reads only titles, sections and names, so it does not restate the code.
- **Is the app layer thin?** `ListModel` is: 183 lines, each command one line, plus `apply` and `register`. `Capture.swift`, `DatePopover.swift` and the key handlers now only route. What is left untested is should-fix 4.
- **Drive coverage lost?** No. Each of 31 keys checked (every menu shortcut and bare key the deleted scripts pressed) is still pressed in a remaining script; `⌘F` is in none, as search is not built; `now` still posts the day-change notification in `capture-date`. `inbox`, `card`, `views` and `esc-new-task` pass on the built `4c141c5` with `key=true`. The full `make check` was not run here.
- **One `CaptureDraft` for the panel and `⌘N`?** Not as the types stand: should-fix 1.

## Should fix

### 1. `ListState` cannot hold or call a `CaptureDraft`
`packages/DootCore/Sources/DootCore/Drafts.swift:11`, `ListState.swift:30-39`

`CaptureDraft` is `@MainActor` (the date parser is); `ListState` is nonisolated. Tried in a scratch copy: adding `case draft(id: UUID, CaptureDraft)` to `Editor` and forwarding the text setter fails with "call to main actor-isolated instance method 'setText' in a synchronous nonisolated context", and `Editor` loses `Equatable` until `CaptureDraft` declares it (it then synthesises).

Fix, before the `⌘N` work builds on it: mark `ListState` `@MainActor` (and the harness and its suite), and make `CaptureDraft` `Equatable`. `ListEffect` and `UndoStep` stay as they are. Also decide what "Undo Discard New Task" brings back: `.reopenNew(TaskRecord)` carries the title only, so a removed date chip or pasted range would be read as a date again.

### 2. A new task field must be added in three places or undo drops it
`apps/Doot/Sources/Doot/TodoItem.swift:43-56`, `packages/DootCore/Sources/DootCore/Tasks.swift`

`TaskRecord` is now what undo snapshots. A field added to `TodoItem` (the note, in M6) and not to `TaskRecord`, `record`, `apply` and the `init` survives an edit but is lost by delete then `⌘Z`. Nothing fails: the mapping is in the app, which has no test target. Fix: when the note lands, add to `inbox.drive` a delete and undo of a task with every field set, checked with `expect`.

### 3. Four rule changes that no unit test catches
`packages/DootCore/Tests/DootCoreTests/ListStateTests.swift`, `DraftTests.swift`

- `ListState.swift:392`: the kept flag never cleared when a task leaves Done. This is the rule behind the open M4.5 bug; pin today's behaviour beside the disabled test.
- `ListState.swift:376`: a command acting on a selected task that is not in the view. This was `undo-other-view.drive`'s point, and that script is deleted.
- `ListState.swift:271`: `pickDate` ignoring the open card and using the selection.
- `Drafts.swift:38`: the ignored ranges not moved when the text changes. `capture-date.drive` still covers it through the panel; a unit test should, since `⌘N` will share it.

### 4. Pure logic still in the views
`apps/Doot/Sources/Doot/MainView.swift:301-306`, `:520-527`

Which sections count as "the header says the date", and the VoiceOver row label (status word, "2d late" to "2 days late", "no date", "has link") are string and rule decisions inside view code. Move both to `DootCore` with tests; the label is what nobody can check by drive.

## Nits

- `ListState.swift:291`: after redoing a step with two parts, the undo title is now the step's name ("Undo Set Date"). Before, each part set the name as it ran, so the last part's won ("Undo Edit Title") (from reading the old code). Better now; say so in DECISIONS, which calls the refactor behaviour-preserving.
- `ListState.swift:154-157`: `openTask` now checks the task still exists after closing the previous card. Before, opening a row while a blank new card was open on that row pointed the editor at a deleted task. Also a fix worth a line.
- `ListState.swift:291`: `w.name = step.name` is redundant (every part already registers under the step's name); the one "surviving" mutation.
- `apps/Doot/Sources/Doot/ListModel.swift:24`: the whole `ListState` is one observed property, so each typed character in a card invalidates every view that reads the model, and the sections and sidebar counts are recomputed. Fine at this size; measure before the list grows.
- `TodoItem.swift:49`: a record is built through `status` and `due`, so an unknown stored status is written back as Todo on the next update. The old snapshot kept the raw values. Only corrupt data shows it.
