# Doot research: case studies, keyboard-first design and HIG compliance

Written 2026-12-10 against the scope in PLAN.md. The working name is now Doot; PLAN.md and the mockups may still say Plonk. Things 3 is covered elsewhere and is not repeated here, except where its Mac shortcuts set a convention.

How to read the evidence:

- **Mobbin** links are screens I looked at. Mobbin has web and iOS only, so nothing here shows a Mac app. Searches for TickTick and Height on web returned other products, so no screen is cited for them.
- **Docs** means the app's own help pages or changelog, fetched today.
- **Verify** marks a SwiftUI or AppKit behaviour I could not test; most pitfalls come from Apple forum threads that predate macOS 27.
- Shortcuts in Part 2 are a proposal. None has been tried in a build. Keys that PLAN.md section 8.2 has already fixed (Return, `⌘↩`, `⌘K`, `⌘T`, Space; Set Date moved from `⌘S` to `⇧⌘D`, `P`) are used as given.
- PLAN.md and the mockup canvas were being edited while this was written. Part 3's checklist is against their state at the end of 2026-12-10 (canvas version 1796834701-b8a8, all 16 frames read).

---

## Part 1: Case studies

### 1. Todoist: quick add and date parsing

**Does well**

- Quick Add is one line. Date phrases are recognised as you type and highlighted in place. When it guesses wrong ("monthly" in "Create monthly report"), clicking the word turns it back into text (docs).
- Every change that moves or hides a task is confirmed with an Undo in the same place: [task completed, Undo](https://mobbin.com/screens/6f00ee53-76bf-447a-bdb2-7b4161d42d94?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [date updated, Undo](https://mobbin.com/screens/75c4093b-73e7-4344-b2e7-54e90d94e58c?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp).
- Shortcuts are printed next to the menu items they trigger ("O then S", "G then A"): [account menu](https://mobbin.com/screens/d462bd7c-3729-4696-a0b4-dfe6f69b2e2b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp).
- List keys (docs): `J`/`K` or arrows to move, `E` complete, `T` set date, `Enter` open, `⌘⌫` delete, `?` shortcut list, `G` then a letter to change view.

**Steal**

- A wrong date parse is undone with one key at the point of error (PLAN.md already has Backspace at the chip; keep it and make it the only mechanism).
- `⌘Z` must undo completion, date changes and "Reschedule", not only delete.
- `J`/`K` as aliases for the arrow keys, and `T` as the date key.

**Avoid**

- Symbol syntax in the capture field (`#`, `p1`, `{}`, `!`, `%`). Each symbol is a character you can no longer type in a title.
- A global "turn off smart dates" setting. Fix the single misparse instead.
- Two-key chords (`G` then `I`). Doot has four views; `⌘1`–`⌘4` covers them.

### 2. Linear: keyboard-first, every command reachable

**Does well**

- One command menu on `⌘K` reaches every page and action (docs). `?` opens a searchable shortcut list (changelog).
- Status can be set directly on the selection with `⌘⌥1`–`9` (changelog), without opening a picker.
- Menus carry their shortcut on the right of each item: [document menu with ⇧P, ⇧R, ⌥F](https://mobbin.com/screens/f71cec1e-a119-485b-9164-969169030e1a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [workspace menu with "G then S"](https://mobbin.com/screens/e8fe60b4-6db4-4485-99b8-3395d69ea7db?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp).
- Each status has its own glyph, so a list reads without colour: [list grouped by status](https://mobbin.com/screens/ed670cda-0527-4716-a1a6-0159f12c4f42?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp).

Not confirmed: Linear's single-key list actions (`C`, `S`, `X`) come from third-party cheat sheets only, so they are not used as precedent below.

**Steal**

- Status set directly on the selection, with no picker: one menu command and shortcut per status.
- The rule "every action is a command with a name". On a Mac that is the menu bar, which also gives a free searchable command list through the Help menu.
- The shortcut shown wherever the action is shown (menus and tooltips; on a Mac, not context menus).

**Avoid**

- A custom command palette for an app with about 25 commands (see improvement 8).
- Property pills, filters and display options. Doot has one list layout.

### 3. Raycast: the hotkey panel

No Mac screens on Mobbin; this is from Raycast's manual and redesign post.

**Does well**

- The window is a search field first. In compact mode nothing else shows until you type.
- A bottom bar names what Enter will do right now and shows the shortcut for more actions; the manual says this is how users learn shortcuts over time.
- `Esc` always goes back one level, then closes.
- The action panel (`⌘K`) lists every action for the selected item with its shortcut on the right, and typing filters it.

**Steal**

- A footer in the capture panel whose hints change with state: empty `Esc Close`; with text `↩ Save · ⇧↩ Save and add another`; with a chip `⌫ Remove`.
- The hotkey toggles: pressing it while the panel is open closes it.

**Avoid**

- A results list, action panel or navigation stack inside the panel. Doot's panel has one job.
- Animation on open. The panel should be built at launch and shown with `orderFront`, not constructed per press.

### 4. Superhuman: teaching shortcuts

**Does well**

- The command palette shows the shortcut beside each command, so using the palette teaches the key: [Mark Done `E`, Remind Me `H`, Star `S`](https://mobbin.com/screens/ab70b686-4510-4974-b9ac-2ae4936aec0a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp).
- Its own write-up sets the rules: same shortcut from every screen, every action is a command, search forgives typos, and commands that do not apply are hidden.

Related, from other apps on Mobbin: a compact shortcut sheet grouped by task ([Dovetail](https://mobbin.com/screens/a4e600bb-d303-45b0-8300-1e7f1417aaef?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)); `Esc` and `↵` printed on the Cancel and Save buttons of an inline task editor ([Fabric](https://mobbin.com/screens/8caa588f-3493-470f-8801-b8b6d5567186?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)); a palette footer with "Navigate ↑↓ · Select ↵ · Close esc" ([Tines](https://mobbin.com/screens/4dfb85c6-2603-4587-aa3b-ae572baea5dd?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp)).

**Steal**

- Selection never gets lost after an action (rules in Part 2, section 3). This is my own rule for a keyboard-driven list, not something sourced from Superhuman.
- One shortcut taught per empty state ("Press ⌘N to add a task here").
- A shortcut sheet grouped by task, one screen, no scrolling.

**Avoid**

- Onboarding sessions, tours and coach marks. A hint in the place you need it is enough.
- Single-key shortcuts for destructive actions (`#` for trash). Doot keeps Delete on the Delete key with Undo.

### 5. TickTick: capture from anywhere

From TickTick's help centre and one review (The Sweet Setup). No web screens on Mobbin.

**Does well**

- A global shortcut opens a task bar from any app.
- Date phrases are parsed, with a setting for whether the phrase stays in the title.

**What the review found lacking**

- The Mac quick-entry box cannot take a link or extra text; the reviewer had to create the task, find it in the app and edit it there.

**Steal**

- Nothing new. It confirms Doot's panel must finish the task in one go: title, date and link without opening the main window. PLAN.md already does this.

**Avoid**

- Settings that tune parsing behaviour. Doot has one behaviour: the phrase leaves the title and becomes a chip; Backspace puts it back.

### Improvements for Doot (ranked)

| # | Improvement | Effort | Screen | Note |
|---|---|---|---|---|
| 1 | Every action is a menu bar command with a modifier shortcut (File, Edit, View, Task, Window, Help). The Help menu's search field then works as a command menu at no cost. | S | Menu bar, main window | Also what makes the app mouse-free; see Part 2. |
| 2 | Selection rules after done, delete, date change and view switch, and `⌘Z` for all of them including "Reschedule". | M | Lists | The largest speed gain for the least UI. |
| 3 | Capture panel opens instantly: created once at launch, no open animation, and the hotkey toggles it. | S | Capture panel | |
| 4 | State-aware key hints in the panel footer (`↩ Save`, `⇧↩ Save and add another`, `⌫ Remove`). | S | Capture panel | Extends the Enter/Esc hints already in PLAN.md frames 10 and 11. |
| 5 | Date by keyboard: `⇧⌘D` opens the popover with the text field focused; `⌘T` sets today; `⇧⌘I` clears the date. | S | Lists, task card, date popover | Uses the parser that already exists. |
| 6 | Shortcuts window on `⌘/`, generated from the same table that builds the menus, plus shortcuts in tooltips. | S | New small window | One table, three uses. |
| 7 | One shortcut taught in each empty state and in the "+ New task" row. | S | Empty states, lists | Copy change only. |
| 8 | Command palette with fuzzy search. | L | New overlay | **Scope add, user decides.** Item 1 gives most of the value. It would need a key other than `⌘K`, which PLAN.md gives to Done. |

Three more decisions for the user. They are new commands, not polish, so they sit outside the ranking. All are **scope add, user decides**:

| Addition | Effort | Screen |
|---|---|---|
| "One day later" `⌥⌘→` and "One day earlier" `⌥⌘←` on the selected task | S | Lists |
| "Copy Link" `⌥⌘C` on the selected task | S | Lists |
| Drag and drop: a link onto the window, a task onto a sidebar view (Part 3, section 12) | M | Main window |

---

## Part 2: Keyboard-first design

### 1. Principles

1. **Every command lives in the menu bar with a modifier shortcut.** This is the Mac convention, it makes every command searchable from Help (`⌘?`), and it works whatever has focus.
2. **Bare keys are aliases, active only when the task list has focus and no text is being edited.** They are handled on the list, never registered as menu key equivalents, because a menu equivalent without a modifier can take the letter away from a text field. **Verify in M1.**
3. **Nothing depends on Tab reaching a button.** By default macOS moves Tab focus only between text fields and lists; buttons and switches join only when the user turns on Keyboard navigation in System Settings. Every control therefore has a path that does not need it.
4. Precedent. Space toggles a checkbox on macOS; `J`/`K` and `T` are Todoist's; `P` is from PLAN.md. PLAN.md takes the rest from Things for Mac, whose own shortcut page confirms them: `⌘N` new, Return open, `⌘↩` save and close, `⌘K` complete, `⌘S` When, `⌘T` today, `⌘1`–`⌘6` lists.

### 2. Shortcut map

**Changed 2026-12-14 (the Linear round, user decision; DECISIONS 2026-12-14, LINEAR-KEYS mapping):** `⌘K` is Search (as `⌘F`), no longer Mark as Done; statuses are `⌥⌘1` Todo, `⌥⌘2` In progress, `⌥⌘3` Done; bare `P`, `⇧⌘K`, `⌥⌘K` are retired; `S` and `⇧⌘S` open the status popover; Set Date… is `⌘D` (bare `D` and `⇧D`), Clear Date `⇧⌘D` (`⇧⌘I` retired); `G` `I`, `G` `E`, `G` `X`; bare `C`, `/`, `?`, `#`; `⌘C` copies rows, `⌥⌘C` copies the link. The tables below are updated; older parts of this file (Parts 3 to 5) keep the keys of their day.

**Added 2026-12-14 (manual order):** `⌥⌘↑` `⌥⌘↓` (Task > Move Up, Move Down) move the selection by hand within its section among the same day's tasks, the keyboard's drag (HIG: every drag has a command). Free in this map; in a text field they would be the field's, but the items are off while a card is open.

**Added 2026-12-14 (pills):** `⌃L` (Linear's add-link key, confirmed by the user's screenshot of Linear's new-issue sheet) opens the link popover beside `⌘L`, and in the capture panel the draft's link pill; caught before the menus, it replaces Cocoa's "center selection" in Doot's fields.

Scope: G = global, M = main window (any focus), L = task list focused and not editing, E = a task open as a card, C = capture panel, D = date popover.

**Global and app**

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Open or close capture panel | `⌥Space` | G | User-configurable. Pressing again closes. Was `⌃⌥Space`, which clashes with the system's next input source (decided in M3, DECISIONS). |
| Show main window | `⌘0` | M | Window menu. Reopens the window if it was closed. |
| Settings | `⌘,` | M | Free with the `Settings` scene. |
| Keyboard shortcuts window | `⌘/` | M | Help menu. `?` is an alias in L. |
| Search commands | `⌘?` | M | System Help menu search. Do not rebind. |
| Close window / Quit | `⌘W` / `⌘Q` | M | Standard. The app keeps running after `⌘W`. |
| Hide or show sidebar | `⌃⌘S` | M | Standard, free with `SidebarCommands`. |

**Views**

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Inbox, Today, Upcoming, Anytime, Done, All, Recently Deleted | `⌘1` … `⌘7` | M | View menu, in sidebar order. Focus lands in the list. Was `⌘1`–`⌘7` for seven views until M4.5 (Part 6), then `⌘1`–`⌘5` (Recently Deleted `⌘5`, 2026-12-10); since 1.1 (2026-12-14) Anytime is `⌘4` as in Things, Done `⌘5`, All `⌘6`, Recently Deleted `⌘7`. |
| Next / previous view | `⌘}` / `⌘{` | M | Wraps through All and Recently Deleted. Same keys as tab switching in Safari. The HIG lists them as align right/left for text, which Doot does not have. |
| Go to Inbox, All, Recently Deleted | `G` then `I`, `E`, `X` | L | Linear's. Within a second; any other key cancels the `G` and does what it does alone. The other views have no Linear twin (`G` `T` is Linear's teams), so `⌘` digits only. |
| Move focus list ↔ sidebar | `Tab` / `⇧Tab` | M | Lists are in the default Tab loop. `←` from the list and `→` or Return from the sidebar are aliases. |
| Search | `⌘F`, `⌘K`, bare `/` | M | `⌘K` is Linear's command menu: typing after it lands in the search field (caught before the menus in the main window only; the panel swallows it). Focuses the toolbar search field: one global search of every task, Done included (Part 4, where the rest of its keys are). `↓` or Return moves to the first result; `Esc` clears it and returns to the list. Was "Filter tasks". |

**List**

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Move selection | `↑` `↓` (`J` `K`) | L | Section headers are skipped. |
| Extend selection / select all | `⇧↑` `⇧↓` / `⌘A` | L | Every task command applies to the whole selection. |
| First / last task | `⌥↑` / `⌥↓` | L | Standard list keys. |
| New task | `⌘N` (`C`) | M | File menu. `C` is Linear's. Adds a row in the current view with that view's default date and opens it as a card with the title focused. |
| Open task | Return | L | Opens the row in place as a card (PLAN.md 8.2): title editable, chips for status, date and link. Same as double-click. |
| Toggle Done | Space or `⌥⌘3` | L / M | Done ↔ Todo. `⌥⌘3` is the Task menu item "Mark as Done" (Linear's status by position). Was `⌘K` until 2026-12-14. |
| Toggle In progress | `⌥⌘2` | M | In progress ↔ Todo, Task menu "Mark as In Progress". Bare `P` (Linear's priority) and `⇧⌘K` retired 2026-12-14. |
| Mark as Todo | `⌥⌘1` | M | Task menu. Was `⌥⌘K`. |
| Status… | `S` or `⇧⌘S` | L / M | The status popover (PLAN 3.5): `1` `2` `3` pick Todo, In progress, Done; `↓` `↑` and Return; `Esc` cancels. Acts on the selection or the open card, one undo step. `⇧⌘S` is Save As in the HIG, which Doot does not have. |
| Set date… | `⌘D` (`D`, `⇧D`) | M | Opens the date popover on the selected row or open card. `⇧D` is Linear's; `⌘D` was Linear's until 2021 and is the HIG's Duplicate, which Doot does not have. Was `⇧⌘D` (decided 2026-12-10) until 2026-12-14. |
| Plan for today (toggle) | `⌘T` (`T`) | M | Since 1.1 (2026-12-15), Things' meaning: plan the selection for today, or take it off Today. "Due today" is the date popover's Today preset. Window tabbing stays off so `⌘T` is not "New Tab". |
| Due tomorrow | `⇧⌘T` | M | |
| Clear date (move to Anytime) | `⇧⌘D` | M | Linear's remove-due-date per cheat sheets only (tier C); was `⇧⌘I` until 2026-12-14. Since 1.1 a task that had a date is sorted, so it goes to Anytime, not back to the Inbox. |
| Move to Anytime / Move to Inbox | `⇧⌘M` | M | Task menu, one item that toggles (Things' Move is `⇧⌘M`; no clash in this map or the system's: `⌘M` minimises, `⇧⌘M` is free). In the Inbox it moves the selection to Anytime, in Anytime back to the Inbox; in All it toggles undated tasks. Off elsewhere and during a search. Dragging rows onto the Inbox or Anytime sidebar item does the same (1.1). |
| Reschedule overdue to today | `⇧⌘R` | M | Same as the Reschedule button. Enabled only when something is overdue. |
| Open link | `⌘O` (`O`) | M | Disabled when the task has no link. |
| Copy | `⌘C` | L | The selected rows' titles, each with its link on the next line. A text field with the keys copies its own text. (Promised here since M1; built 2026-12-14.) |
| Copy link | `⌥⌘C` | M | Edit menu. The targets' links, one per line; off without one. |
| Edit link… | `⌘L` | M | Task menu (1.1, the property standard, PLAN 3.5): opens the link popover on the open card or the one selected row; off for a multi-selection, a new task's card, Recently Deleted, under a popover or a sheet. `⌘L` was free: nothing in this map, no standard menu item, and no text-field binding on macOS (Safari's "Open Location" is app-specific). As a menu equivalent it reaches an open card too, which is wanted. The bare-letter alias comes with the shortcut round. |
| Copy | `⌘C` | L | Title, and the link on a second line. |
| Delete | `⌫` or `⌘⌫` | L | Edit menu "Delete": to Recently Deleted. No confirmation; undo instead. Only from the list: a text field with the keys takes `⌘⌫` (and `⇧⌘⌫`, `⌥⌘⌫`) itself (2026-12-10). |
| Undo / Redo | `⌘Z` / `⇧⌘Z` | M | Covers delete, recover, status, date, title, reschedule and create. Not Delete Immediately or Empty, which clear it. |

**Recently Deleted** (2026-12-10, user request; Finder's Trash keys)

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Recover | `⌘⌫` (`#`, Linear's) | L in Recently Deleted | Edit menu's Delete item, titled Recover there (Finder's Put Back). Back to its home view; undoable. |
| Delete immediately… | `⌫` or `⌥⌘⌫` | L in Recently Deleted | Edit menu, right-click. A confirmation sheet: Return deletes, `Esc` cancels. Not undoable. |
| Empty Recently Deleted… | `⇧⌘⌫` | M | Edit menu, the view's Empty toolbar button. Off when empty. A confirmation naming the count: Return empties, `Esc` cancels. Not undoable. |

Space, `S`, `T`, `D`, `O`, Return and the Task menu do nothing on a deleted task: it is read only until recovered.

"Move between views" means two things. Navigating is `⌘1`–`⌘7`. Moving a task is changing its date (`⌘T`, `⇧⌘T`, `⌘D`, `⇧⌘D`), its status (In progress puts it in Today), or, undated, Move (`⇧⌘M`) between the Inbox and Anytime, because a view is only where its date, status and that one flag put it.

**Task open as a card**

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Edit the title | type | E | The title field has focus on open, cursor at the end. |
| Title to note and back | `Tab` or `↓`; `⇧Tab`, or `↑` on the note's first line | E, C | Part 5, 3. Text-field keys, not menu equivalents: the list's `↑` `↓` move the selection only while the list has focus. |
| Change status | `⇧⌘S`, `⌥⌘1`, `⌥⌘2`, `⌥⌘3` | E | `⇧⌘S` opens the status popover on the status chip; the chip opens it too. |
| Change date | `⌘D`, `⇧⌘T`, `⇧⌘D`; plan with `⌘T` | E | `⌘D` opens the popover anchored to the date chip. |
| Open link | `⌘O` | E | |
| Edit link | `⌘L`, or a click on the link chip | E | The link popover; Return saves, Esc cancels. |
| Close | `⌘↩` | E | Closes and keeps the changes (PLAN.md 8.2). `⌘Z` after closing reverts them. The row stays selected. |
| Close and revert | `Esc` | E | Decided 2026-12-10, no confirmation: a new, never-saved task is discarded (with text, `⌘Z` "Undo Discard New Task" brings it back open with the text); an existing title goes back to what it was when the card opened (if it had changed, `⌘Z` "Undo Revert Title" puts the typed title in); with nothing typed it just closes. Status and date changes made in the card stay: each is its own undo step. |
| Close with Return | Return | E | Suggestion, not in PLAN.md: the title is a single line, so plain Return can close too. |
| Delete to the start of the line | `⌘⌫` | E | The field's own key, never Delete Task (user report 2026-12-10: it deleted the task). Close the card and press `⌘⌫` on the list to delete. |

Bare keys (Space, `S`, `T`, `D`, `O`, `J`, `K`, `C`, `/`, `?`, `#`, `G`) are off while a card is open, because a text field has focus. Standard text shortcuts (`⌘A`, `⌘Z`, `⌥←`) belong to the field. An empty new task is discarded on close. `Esc` discards or reverts; `⌘↩` and Return keep (decided 2026-12-10).

**Capture panel**

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Save and close | Return or `⌘↩` | C | Focus returns to the app you were in. `⌘↩` added in M5 (Part 5 §4). |
| Save and add another | `⇧Return` | C | The title and link clear, the date chip stays, "Added: …" shows briefly (M5, Part 5 §4). |
| Paste | `⌘V` (any paste) | C | A link becomes the chip; the rest of the paste becomes the title (M5). |
| Remove last chip | `⌫` with the cursor at the start of the field | C | Removes the link chip, then the date chip (which restores its words). Same as tokens in Mail's address field. |
| Close | `Esc`, or the hotkey (`⌥Space`) again | C | Discards what was typed (PLAN.md 8.3). |

No main-window command may fire while the panel is key. Verified in M3 (`scripts/check/capture-keys.drive`).

**Date popover**

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Type a date | text, then Return | D | Field is focused on open. The resolved date shows beside it before Return. |
| Move through presets | `↓` `↑` from the field | D | Today, Tomorrow, Next week, Next month, No date. Return picks. |
| Calendar | `↓` past the last preset, then arrows and Return | D | The system graphical `DatePicker`. It ships only if it can be driven this way on macOS 27 (**verify in M2**); otherwise the popover is the field and the presets. |
| Close without change | `Esc` | D | Focus returns to the row. |

### 3. Focus and selection

Two things are tracked: which region has keyboard focus (sidebar, list, a text field) and which rows are selected. The list always has a selection when it has rows.

| Moment | Focus | Selection |
|---|---|---|
| Launch, or window reopened | List, in Today | First row (In progress, else Overdue, else Today). |
| Switch view (`⌘1`–`⌘7`, `⌘}` `⌘{`) | List | The row last selected in that view if it is still there, else the first row. |
| Switch view in the sidebar (`↑` `↓`, click) | Stays in the sidebar; `→` or Return enters the list (decided 2026-12-10, matching the mouse-free audit) | Same as above. |
| Capture panel opens | Panel text field | Main window untouched. |
| Capture saved | Back to the previous app. Doot is never activated. | If the main window is visible, the new row appears but selection does not move. |
| `⌘N` | Title field of the new card | After `⌘↩`, the new row is selected. After `Esc` it is discarded and the neighbouring row is selected. |
| Open a task (Return) | Title field of the card | The row stays selected underneath. |
| Close a card | List | The same row. |
| Mark Done | List | Stays on the same row, because Done tasks stay in place until the end of the day. Space again undoes it. |
| Status or date change that removes the row from this view | List | Next row; if none, previous row. |
| Delete | List | Next row; if none, previous; if the list is now empty, focus stays on the list region and the empty state shows. |
| Undo | List | The restored or changed row. |
| Popover closes | List | The row it was opened from, or its neighbour if it left the view. |
| Search cleared with `Esc` | List | The view and the row from before the search (Part 4, section 4, has the other search rows). |
| Settings or shortcuts window closes | Where it was before | Unchanged. |

Rules that keep bare keys safe:

- They run only when the list is the focused region and no card is open.
- They are ignored when any modifier other than Shift is down.
- The sidebar, search field, popovers and panel never act on `S`, `T`, `D`, `O`, `C` or Space as task commands. Bare keys are matched on the typed character (`⇧D` is "D", `?` and `#` wherever the layout puts them), never with Command, Option or Control.

### 4. Mouse-free audit

"Default" is a path that works with macOS as shipped. "With Keyboard navigation" is what Tab adds once the user turns on System Settings > Keyboard > Keyboard navigation.

| Screen / control | Default path | With Keyboard navigation | Hard in SwiftUI? Workaround |
|---|---|---|---|
| Sidebar | `⌘1`–`⌘7` from anywhere. Or `⇧Tab` from the list, `↑` `↓`, then `→` or Return to enter the list. | Same. | No. Use `List(selection:)`. |
| Task list | Focused on launch. `↑` `↓`, all L keys. | Same. | Bare keys need `onKeyPress` on the list. **Verify** that Space and Return reach it and are not consumed by `List`. |
| "+ New task" row and the New Task toolbar button | `⌘N`. | Tab to the button, Space. | No. The button and the menu item call the same action. |
| Task open as a card | Return on a row opens it with the title focused. Type; `⇧⌘S` or `⌥⌘1`–`⌥⌘3` for status; `⌘D` or `⌘T` for the date; `⌘O` for the link; `⌘↩` or `Esc` closes. | Tab also moves from the title to the three chips; Space activates one. | **Yes.** Text fields inside `List` rows have a history of focus bugs on macOS. Show the `TextField` only in the open row and set `@FocusState` one run-loop turn after it appears. Fallback: an `NSTextField` in `NSViewRepresentable`. `⌘↩` needs a menu item (File > Close Task) so it works wherever focus is in the card. **Verify in M1.** |
| Status circle | Space, `S`, or `⇧⌘S`, `⌥⌘1`–`⌥⌘3`. | Tab does not reach it unless made focusable; not needed. | No, as long as the circle is not the only way. |
| Status menu (right-click) | Task menu: Status… (`⇧⌘S`), Mark as Todo, In Progress, Done (`⌥⌘1`, `⌥⌘2`, `⌥⌘3`). | `⌃Return` may open the context menu on the selection. **Verify on 27.** | **Yes.** SwiftUI has no API to open a context menu from a key. Do not rely on it; the Task menu is the keyboard path. |
| Link on a row | `⌘O` or `O` opens it; `⌘L` edits it (the link popover). | Not needed. | No. The host label opens the popover, anchored at the row's right end. |
| Due text on a row, date chip in a card (open the popover) | `⌘D`, `D` or `⇧D`. | Not needed. | Popover must be anchored to the selected row or the chip, not to the mouse location: keep a "popover item ID" in state and attach `.popover` there. |
| "Reschedule" button | `⇧⌘R`. | Tab, Space. | No. |
| Date popover: text field | Focused on open. Type, Return. | Same. | Set focus with `@FocusState` in `onAppear`; **verify** it takes on first open. |
| Date popover: presets | `↓` from the field, Return. | Same. | Build the presets as a small `List(selection:)` or handle `↓`/`↑`/Return on the field with `onKeyPress`. Plain `Button`s would not be reachable by default. |
| Date popover: calendar | `↓` past the last preset moves focus into it; arrows; Return. | Tab also reaches it. | **Yes.** It is the system graphical `DatePicker`. Whether it takes focus from code and moves by arrow key on 27 is **unverified (check in M2)**. Rule: it ships only if it works from the keyboard. If it does not, remove it; the field and presets already reach every date. Do not build a custom grid. |
| Search field (toolbar) | `⌘F`; `↓` or Return to results; `Esc` clears. In a narrow window the field is a magnifying-glass button until `⌘F` or a click (DECISIONS 2026-12-10). | Same. | `.searchable` plus `.searchFocused` for `⌘F`. Verified in M6: `↓` never reached SwiftUI from `.searchable`'s field, so Doot uses the fallback, an `NSSearchField` in a toolbar item (Part 4, section 7; DECISIONS M6). |
| Empty state ("New Task" button) | `⌘N`. `⌘1`–`⌘7` still work. | Tab, Space. | **Yes.** An empty `List` may not take focus, so list-level `onKeyPress` will not fire. All commands needed here are menu commands, which do not depend on focus. Keep the `List` in the hierarchy with the empty view as an overlay so focus has somewhere to rest. |
| Capture panel: field | Focused on open. Type, `⌘V`, Return, `⇧Return`, `Esc`. | Same. | **Yes.** It is an AppKit `NSPanel`. Main-menu key equivalents may still fire while it is key, acting on the hidden main window. Override `performKeyEquivalent` on the panel: pass `⌘V` `⌘C` `⌘X` `⌘A` `⌘Z` `⇧⌘Z` to the field and swallow the rest. **Verify in M3.** |
| Capture panel: chips and their x | `⌫` at the start of the field removes the last chip. | Not needed. | Detect "Backspace at position 0" with `onKeyPress(.delete)` and the field's selection; **verify** the selection API on 27, else use an `NSTextField` delegate (`deleteBackward:`). |
| Capture panel: clipboard hint | `⌘V`. | n/a | No. It is a label, not a control. |
| Settings: hotkey recorder | `⌘,`, then Tab to the recorder. Focusing it starts recording; press the new shortcut. `Esc` cancels, `⌫` clears, Tab leaves. | Same. | No. `KeyboardShortcuts.Recorder` is an `NSSearchField`, so Tab reaches it by default. It deliberately skips initial focus so opening Settings does not start a recording (read from the package source). |
| Settings: "Launch at login" and "Fetch link titles" switches | Mirror both as checkable items in the app menu (Doot > Launch at Login, Doot > Fetch Link Titles). Reach them with `⌘?` and typing the name, or `⌃F2` and arrows. | In Settings: Tab to the switch, Space. | **Yes.** Switches are not in the default Tab loop and SwiftUI offers no override. The menu items are the workaround; they bind to the same `@AppStorage` values. |
| Sidebar toggle (toolbar) | `⌃⌘S`. | Tab, Space. | No. Free with `NavigationSplitView`. |
| Recently Deleted: Recover, Delete Immediately, Empty | `⌘⌫`, `⌫` or `⌥⌘⌫`, `⇧⌘⌫`; the confirmation sheet takes Return and `Esc`. | Tab, Space on the Empty toolbar button and the sheet's buttons. | No. Menu items; the sheet is an `NSAlert` with Return and `Esc` equivalents. |
| Shortcuts window | `⌘/` opens, `⌘W` or `Esc` closes. | Same. | No. Read-only. |
| Menu bar | `⌃F2` (system), or `⌘?` and type. | Same. | No. |
| Window | `⌘W` closes, `⌘0` or the Dock reopens, `⌘M` minimises, `⌃⌘F` full screen. | Same. | No. |

Hard spots in one list: the title field of an open card inside a `List`, the popover calendar, opening the context menu by key, the Settings switches, the empty list losing focus, and menu shortcuts leaking into the capture panel.

### 5. Discoverability

- **Menu bar**, in HIG order. Doot: About, Settings…, Launch at Login, Fetch Link Titles, then the standard items. File: New Task, Open Task, Close Task, Open Link, Close Window. Edit: Undo, Redo, Cut, Copy, Copy Link, Paste, Delete, Select All, Find > Search. View: the seven views, Next View, Previous View, Hide Sidebar, Enter Full Screen. Task: Status…, Mark as Todo, Mark as In Progress, Mark as Done, Set Date…, Plan for Today, Due Tomorrow, Clear Date, Edit Link…, Move to Anytime (Move to Inbox), Reschedule Overdue. Window: Minimize, Zoom, Bring All to Front, the main window (`⌘0`). Help: Keyboard Shortcuts.
- **Bare keys do not appear in menus.** They appear in the shortcuts window and in tooltips. The context menu shows no shortcuts at all (HIG rule).
- **Shortcuts window (`⌘/`).** A small separate window, not a modal sheet, so it can stay open while you try the keys. Four groups (Capture, Move around, Change a task, Dates), built from the same command table as the menus so it cannot go out of date. It shows the capture hotkey as currently set.
- **Tooltips** via `.help("Mark as done (Space)")` on the status circle, `+`, Reschedule, link and due text.
- **Empty states** name one shortcut each: Inbox shows the capture hotkey, Today and Upcoming show `⌘N`.
- **Capture panel footer** shows the keys that apply to the current state.
- No tour, no first-run sheet.

### 6. Accessibility

**VoiceOver**

- A row is one element: "Send November invoice, to do, due today". Add "has link" when it has one. Overdue reads "2 days late".
- The status circle is not a separate stop. Its actions are custom actions on the row (`accessibilityAction(named:)`): Mark as done, Mark in progress, Set deadline, Add link or Edit link (the link popover, 1.1), Open link (with a link), Delete.
- Section headers get the header trait so the rotor can jump between days.
- Sidebar rows read label and count: "Today, 4 tasks".
- Chips read "Deadline, Friday 11 December, remove button".
- When a date phrase is recognised, post an announcement ("Deadline set to Friday 11 December"), because the words disappearing from the field is silent otherwise.

**Full Keyboard Access and Keyboard navigation**

- Do not hide focus rings (`focusEffectDisabled`) on anything interactive.
- Custom controls (status circle, chips) need a visible focus state of their own.
- Test once with Keyboard navigation on and once with Full Keyboard Access on: Tab order should be sidebar, search field, list.

**Motion, contrast, colour**

- With Reduce Motion on: no strike-through animation, no row slide on delete, no panel fade.
- Status is never colour alone: three different glyphs, and overdue has text.
- Honour Increase Contrast for the tertiary grey used on Done rows.

### 7. SwiftUI implementation notes

**Commands**

- Declare everything in `.commands { }`: `CommandGroup(replacing: .newItem)`, `CommandGroup(after: .pasteboard)`, `CommandMenu("Task")`, `SidebarCommands()`, `CommandGroup(replacing: .help)`.
- Commands read the selection through `@FocusedValue`. Publish it with `focusedSceneValue`, not `focusedValue`: the latter is nil whenever focus is outside the publishing view, which greys out the Task menu while the sidebar has focus.
- Disable, do not hide, commands that do not apply (`.disabled(selection.isEmpty)`).
- One `[Command]` table (title, shortcut, bare-key alias, group) feeds the menus, the shortcuts window and the tooltips.
- Set `NSWindow.allowsAutomaticWindowTabbing = false` so the system does not add tab commands and `⌘T` is free.

**Bare keys**

- `List { }.onKeyPress { press in … }` with three guards: `openCardID == nil`, modifiers empty or Shift only, and a known character. Return `.ignored` for everything else so arrows and type-ahead still work.
- **Verify in M1:** whether `List` consumes Space or Return before `onKeyPress` sees them, and whether the list's type-to-select fights the letter keys.
- Delete: `.onDeleteCommand` on the list, plus the Edit > Delete menu item.
- `Esc`: `.onExitCommand`.
- Tab and Shift-Tab cannot be intercepted with `onKeyPress` (forum report). The design above never needs to.

**List and selection**

- `List(selection: $selection)` with `Set<TodoItem.ID>`. Arrow keys, Shift-arrows and `⌘A` come free.
- Never render the same task twice in one `List` (for example in "In progress" and again under its day in Today). Duplicate IDs break selection and keyboard movement.
- `J`/`K` must move the selection by hand and scroll to it with `ScrollViewReader`. A forum report says `List` does not always scroll a keyboard-focused row fully into view; **verify**.
- macOS 15 moved `List` off `NSTableView` for flat content (Apple forum reply), so older advice about table behaviour may not hold. Test on 27 only.
- Per-view "last selected" is a `[ViewKind: TodoItem.ID]` dictionary in the window's state.

**Focus**

- One `@FocusState` enum for the window: `.sidebar`, `.search`, `.list`, `.cardTitle(id)`.
- Setting focus in the same update that inserts the view often does nothing. Set it in `.task` or `onAppear` of the new field.
- `defaultFocus` sets the launch focus to the list.

**Undo**

- `.modelContainer(for: TodoItem.self, isUndoEnabled: true)` ties SwiftData to the window's undo manager.
- Wrap "Reschedule" in one undo group so a single `⌘Z` reverses all of it.
- **Verify in M3:** tasks saved from the capture panel go through the same model context, and whether their creation should be undoable from the main window at all. Simplest answer: it is not; delete the task instead.
- While a title is being edited, `⌘Z` belongs to the text field.

**Capture panel (AppKit)**

- `canBecomeKey = true`, `.nonactivatingPanel`, created once and reused.
- Key-equivalent filter as described in the audit. Without it `⌘1` or `⌘N` pressed in the panel may change the hidden main window.
- On `resignKey`, hide and keep the draft for the next open; `Esc` discards (M5, Part 5 §4 item 5; was "discard").

**One check to leave behind**

- A unit test over the command table: no two commands share a shortcut, no bare-key alias is also a menu equivalent, and none of `⌘Q ⌘W ⌘H ⌘M ⌘, ⌘Tab ⌘Space ⌥⌘D ⌥⌘Esc ⌃⌘F ⌃⌘Q ⌘? ⇧⌘3 ⇧⌘4 ⇧⌘5` is reassigned, and no in-app shortcut uses Control except the two system-standard ones (`⌃⌘S`, `⌃⌘F`).

---

## Part 3: Apple HIG compliance

Source: the current Human Interface Guidelines on developer.apple.com, fetched 2026-12-10 (page list under Sources). Each rule below is paraphrased from the named HIG page. "Mockups" means the mockup canvas (16 frames), read as source, not edited.

One limit: the mockups are HTML drawings, so they hand-draw things the real app gets from the system (window frame, sidebar glass, menus). Those are flagged only where the drawing shows a design choice that would break the HIG if built as drawn.

### 1. Window anatomy

HIG (Windows, Sidebars, Split views, Toolbars):

- A window has a frame and a body. The toolbar lives in the frame, below or merged with the title bar. Avoid custom window frames and controls.
- Give every window a useful title, under about 15 characters, and never the app name. The title area may be left visually empty if it would repeat what is on screen.
- Prefer the system toolbar. Every toolbar item must also be a menu bar command. Leading edge: sidebar toggle and title. Trailing edge: primary action and search.
- Sidebar: let people hide it, offer more than one way to bring it back (toolbar button and a menu command with a shortcut), keep to two levels, use SF Symbols, and keep nothing critical at the bottom. Row height and icon size follow the system sidebar size setting.
- Sidebars and toolbars float in the Liquid Glass layer above the content.

For Doot:

- PLAN.md section 8.5 now matches this: `NavigationSplitView`, a unified toolbar with the view name as title and the date as subtitle, and one trailing group with Filter and New Task. The mockups draw it that way. (Since Part 4: New Task and the system search field; the two search frames draw that.)
- Both toolbar items need menu commands: File > New Task `⌘N` and Edit > Find > Search `⌘F`.

### 2. Standard and custom controls

Rule (Windows, Toolbars, Materials): prefer system components; they pick up Liquid Glass, vibrancy, focus rings and accessibility for free.

Standard, no justification needed: sidebar `List`, task `List`, toolbar, `TextField`, context menu, popover, `Toggle`, `ContentUnavailableView`, `Settings` scene, menus.

Custom, each with its reason:

| Custom control | Why standard will not do | Constraint |
|---|---|---|
| Status circle with three states | A checkbox has two states (plus "mixed", which means something else). The HIG describes a checkbox as a small square, so a circle is a departure; Reminders is the system precedent PLAN.md cites. | Hit area at least 20x20 pt. Not a separate VoiceOver stop: its state is read with the row and its changes are row actions (Part 2, section 6). |
| Open-in-place task card | The HIG has no pattern for editing a list row in place with extra fields; its alternatives are an inspector or a popover, both heavier. | Built from a standard text field and buttons, no glass. It dims the rest of the list, so it acts like a mode: `Esc`, `⌘↩` and a click outside must all leave it, and none may lose changes. |
| Date and link chips | No system token control in SwiftUI. | Capsule in the content layer, standard material, not glass. |
| Capture panel | No system quick-entry window. Spotlight is the precedent. | See section 5. |
| Hotkey recorder | No system recorder control. | From the `KeyboardShortcuts` package; an `NSSearchField` underneath. |
| Key hints in the capture footer | No system equivalent. | Text only, secondary label colour. |

Not custom, even though the mockups have to draw them by hand: the popover's calendar (the system graphical `DatePicker`) and the status menu (a system context menu).

### 3. Menus

HIG (The menu bar):

- Order: App, File, Edit, Format, View, app-specific menus, Window, Help. Keep the standard menus and their order.
- Always show the same items; disable what does not apply, never hide it.
- App menu: About first in its own group, then Settings…, then optional app-level items in the same group, then Services, Hide, Hide Others, Show All, Quit.
- File menu can be renamed or dropped if the app has no files. "New Item" names what is created. "Open" may open the selected item.
- Edit: Undo and Redo at the top, naming the action ("Undo Delete Task"). "Delete", not "Clear" or "Erase". Find items usually live here.
- View: provide it even if small. Show/Hide Sidebar text reflects the current state. Enter Full Screen goes here.
- App-specific menus sit between View and Window.
- Window: provide it even with one window, with Minimize and Zoom so keyboard users can reach them. Do not list panels.
- Help: at the trailing end. The HIG says the search field appears when help uses the Help Book format. AppKit normally adds it to any Help menu; **verify** on 27, because improvement 1 depends on it.
- Context menus (Context menus page): every item must also exist in the main interface; hide items that do not apply; do not show keyboard shortcuts.

Where Doot's commands go:

| Menu | Items |
|---|---|
| Doot | About Doot · Settings… `⌘,`, Launch at Login, Fetch Link Titles · Services · Hide Doot, Hide Others, Show All · Quit Doot |
| File | New Task `⌘N` · Open Task (no key equivalent; Return is handled by the list), Close Task `⌘↩`, Open Link `⌘O` · Close Window `⌘W` |
| Edit | Undo, Redo · Cut, Copy, Paste, Delete, Select All · Find > Search `⌘F` |
| View | Inbox, Today, Upcoming, Done `⌘1`–`⌘4` · Next View `⌘}`, Previous View `⌘{` · Hide Sidebar `⌃⌘S` · Enter Full Screen `⌃⌘F` |
| Task | Status… `⇧⌘S`, Mark as Todo `⌥⌘1`, Mark as In Progress `⌥⌘2`, Mark as Done `⌥⌘3` · Set Date… `⌘D`, Plan for Today `⌘T` (1.1), Due Tomorrow `⇧⌘T`, Clear Date `⇧⌘D` · Edit Link… `⌘L` · Move to Anytime / Inbox `⇧⌘M` · Reschedule Overdue `⇧⌘R` (2026-12-14) |
| Window | Minimize, Zoom · Bring All to Front · Today (the main window) `⌘0` |
| Help | Doot Help · Keyboard Shortcuts `⌘/` |

No Format menu: Doot has no formatted text.

### 4. Settings window

HIG (Settings):

- Opened from the App menu and `⌘,`. No settings button in a toolbar.
- Minimize and zoom buttons dimmed.
- With one pane, the title is "App Name Settings".
- Few settings, plain language, good defaults. Do not duplicate system settings, and do not offer an app-only light/dark switch (Dark Mode page).
- Switches, checkboxes and radio buttons belong in the window body. A switch carries more weight than a checkbox; do not swap one for the other mid-design (Toggles page).

For Doot: one pane, three rows, title "Doot Settings", built with the `Settings` scene and a grouped `Form` so the system sets the chrome. Launch at Login also appears in System Settings > Login Items; that is the same switch seen from two places, so read its state from `SMAppService.status` each time the window opens.

### 5. Panels, popovers, sheets and the capture panel

HIG:

- **Panels** float above other windows for controls or information about the current content. They have a short noun title and a title bar, are hidden when the app is inactive, are not listed in the Window menu, and do not minimise. Prefer simple adjustment controls over typing. Prefer standard panels to dark HUDs.
- **Popovers** hold a small amount of related functionality, with the arrow pointing at what opened them. When a popover closes because of a click outside, save the work.
- **Sheets** on macOS are always modal to their window. Use one to request specific information or finish a simple task. Use a panel instead when people go back and forth between input and results.

For Doot:

- **Date popover.** Arrow points at the row's due text or the card's date chip, or at the row when opened by key. Picking a preset or a day applies at once. A date typed and resolved is applied on Return and also on click-outside. `Esc` is the only way to cancel.
- **Shortcuts reference.** A small ordinary window, not a sheet, so it can stay open beside the list.
- **No sheets and no alerts in v1, except before a permanent delete.** Delete relies on Undo (it moves the task to Recently Deleted). Delete Immediately and Empty Recently Deleted cannot be undone, so each asks first, in a sheet on the main window naming what goes (2026-12-10). The delete button is the default, as in Finder's Empty Trash; `Esc` cancels.
- **Capture panel.** This is the one deliberate departure. The HIG's panel is an inspector that belongs to an active app. Doot's is a quick-entry window over other apps, so it is shown while Doot is inactive, has no title bar and is built around a text field. The precedent is Spotlight. Rules that still apply and are followed: not in the Window menu, no minimise, system material rather than a hand-drawn one, light and dark follow the system (no HUD style), and it gets an accessibility title ("New Task") since it has no visible one. As a non-activating `NSPanel` it becomes key without activating Doot, which matches the HIG's description of a panel being key while another window stays main.

### 6. Typography

HIG (Typography): the macOS system font is SF Pro, default size 13 pt, minimum 10 pt. macOS has no Dynamic Type. Use the built-in text styles:

| Style | Size / line height | Weight | Emphasized |
|---|---|---|---|
| Large Title | 26 / 32 | Regular | Bold |
| Title 1 | 22 / 26 | Regular | Bold |
| Title 2 | 17 / 22 | Regular | Bold |
| Title 3 | 15 / 20 | Regular | Semibold |
| Headline | 13 / 16 | Bold | Heavy |
| Body | 13 / 16 | Regular | Semibold |
| Callout | 12 / 15 | Regular | Semibold |
| Subheadline | 11 / 14 | Regular | Semibold |
| Footnote | 10 / 13 | Regular | Semibold |
| Caption 1 | 10 / 13 | Regular | Medium |
| Caption 2 | 10 / 13 | Medium | Semibold |

Doot's mapping, which PLAN.md section 8.5 now states too (use `.font(.body)` and friends, never fixed sizes):

| Element | Style |
|---|---|
| Window title and subtitle | Drawn by the system toolbar |
| Capture field | Title 1 |
| Day number in a day header, empty-state headline | Title 2 |
| Section header | Headline |
| Task title, sidebar item, menu text, settings labels | Body |
| Chips | Callout |
| Row metadata, sidebar counts, key hints, settings help text | Subheadline |

### 7. Color

HIG (Color, Dark Mode, Accessibility):

- Use system and semantic colours through the API; do not hard-code their values, and do not use a semantic colour for another purpose.
- One colour, one meaning.
- Never colour alone for status or interactivity.
- The app accent colour applies to buttons, selection and sidebar icons, but only while the user's system accent is Multicolor. Otherwise the user's colour replaces it.
- Custom colours need light, dark and increased-contrast variants (asset catalog Color Set).
- Contrast at least 4.5:1 for text. If the default palette misses it, the Increase Contrast variant must meet it.
- No app-specific appearance setting.

For Doot:

- Text: `.primary`, `.secondary`, `.tertiary`. Separators: `Color(.separatorColor)`. Backgrounds: system.
- Indigo #5B5BD6 is the `AccentColor` asset and nothing else. Never read it as a hex in code. Selection highlight comes from the system, so the selected sidebar row is not always lilac.
- Status colours: `.orange`, `.green`, `.red` system colours, which carry their own dark and increased-contrast variants. Because the accent can become any colour, status must stay readable by glyph shape alone, which it does.
- Red means overdue only. Do not also use it for Delete in the context menu.

### 8. Materials and Liquid Glass

HIG (Materials):

- Liquid Glass is the layer for controls and navigation that floats above content. Do not use it in the content layer.
- Standard components adopt it automatically. Apply glass effects to custom controls sparingly.
- Use the regular variant. Clear is only for components over photos or video, with a dimming layer.
- Apply colour to glass sparingly; tint a background for a primary action rather than colouring its symbol.
- In the content layer use standard materials, chosen by purpose and not by how they look.
- Test with Reduce Transparency and Increase Contrast.

For Doot: glass appears in exactly three places, all from the system: the sidebar, the toolbar, and menus and popovers. The capture panel is the one custom surface and uses the regular glass variant through the system API. Rows, chips, section headers and the empty state are content: no glass, no blur.

### 9. SF Symbols

HIG (SF Symbols):

- Use symbols for interface icons; they adapt to weight, size, Dark Mode and accent colour.
- Fill variants can indicate selection; choose a rendering mode on purpose.
- The licence forbids SF Symbols, or images confusingly similar to them, in app icons and logos.

For Doot: the symbol table in PLAN.md section 11 is fine. The mockups' hand-drawn SVG icons are stand-ins; the app uses the real symbols with `Label`. The four calendar views share one symbol, which is allowed but makes the sidebar harder to scan; the labels carry the difference.

### 10. Keyboard

HIG (Keyboards):

- Support Full Keyboard Access.
- Respect standard shortcuts. Redefine one only if its standard action makes no sense in the app.
- Define custom shortcuts only for the most-used commands.
- Command is the main modifier, Shift the secondary for a related command, Option sparingly for less common ones. Avoid Control: the system uses it.
- Do not write Shift for the upper character of a key: it is `⌘?`, not `⇧⌘/`.

How Part 2 measures up:

Every shortcut in Part 2 was checked against the HIG's standard shortcut table.

| Shortcut | HIG standard meaning | Verdict |
|---|---|---|
| `⌘N`, `⌘W`, `⌘Q`, `⌘,`, `⌘Z`, `⇧⌘Z`, `⌘A`, `⌘C`, `⌘V`, `⌘F`, `⌘?`, `⌃⌘F` | Same | Standard. |
| `⌘O` Open Link | Open a document | Fits: the HIG says Open "can open the selected item". |
| `⌘S` Set Date | **Save** | Redefined, and the riskiest one: people press `⌘S` by reflex while typing, and in an open card that would pop the date popover. The HIG allows redefining only when the standard action "doesn't make sense"; Doot saves automatically, so that holds, and Things does the same. **Decided 2026-12-10: `⇧⌘D`; `⌘S` stays unbound.** |
| `⌘T` Due Today (Plan for Today since 1.1) | Show Fonts | Redefined. Doot has no fonts; Things uses it the same way (its "When: Today"). |
| `⌘{` `⌘}` Previous/Next View | Align left/right | Redefined. No text alignment in Doot; Safari uses them for tabs. |
| `⌥⌘C` Copy Link (scope add) | Copy Style | Redefined. No text styles in Doot. |
| `⌘K`, `⇧⌘K`, `⌥⌘K`, `⇧⌘T`, `⇧⌘I`, `⇧⌘R`, `⌘1`–`⌘4`, `⌘0`, `⌘/`, `⌘↩`, `⌘⌫`, `⌥⌘←`, `⌥⌘→` | Not in the table | Free. Shift marks the related command and Option the less common one, as the HIG asks. |
| `⌃⌥Space` capture hotkey | Uses Control | A global hotkey has to avoid the Command-Space family, so Control is normal here. But from memory (not on the HIG page) the system assigns `⌃⌥Space` to "select next input source" when more than one keyboard layout is installed. Verified in M3: it is (symbolic hotkey 61, enabled), so the default is `⌥Space`; the recorder warns on system conflicts. |
| `⌃⌘S` sidebar | System standard | Standard. |

### 11. Undo and redo

HIG (Undo and redo): Undo and Redo sit at the top of Edit with `⌘Z` and `⇧⌘Z`. Say what will be undone. Show the result when it is off screen. Allow many levels. Offer batch undo for related changes. Add undo buttons only when needed.

For Doot: set an action name on every change ("Undo Mark as Done", "Undo Reschedule 3 Tasks"). After an undo, select the affected row; if it is not in the current view, switch to a view that shows it. No undo toasts or buttons.

### 12. Drag and drop

HIG (Drag and drop): support it throughout the app, because people try it everywhere. Always offer another way to do the same thing. On macOS, consider letting people drag content out to the Finder and other apps.

PLAN.md parks drag and drop. The HIG does not make it mandatory, but a Mac list app with none feels unfinished. Smallest useful set, all with keyboard equivalents already in Part 2:

| Drag | Result | Effort |
|---|---|---|
| A link or text from another app onto the task list | New task, as if pasted into the capture panel | S |
| A task row onto a sidebar view | Sets its date to that view's default | S |
| A task row out to another app | Its link, else its title as text | S |

**Scope add, user decides.**

### 13. Accessibility

HIG (Accessibility):

- Text at least 4.5:1 against its background.
- macOS controls: 28x28 pt by default, 20x20 pt minimum.
- Text: 13 pt default, 10 pt minimum.
- Do not rely on colour alone.
- Honour Reduce Motion, Increase Contrast and Reduce Transparency.
- Do not override system shortcuts; test with Full Keyboard Access and VoiceOver.

Part 2 section 6 covers the VoiceOver labels and motion. Numbers that matter for the mockups are in the checklist.

### 14. App icon

HIG (App icons), for iOS, iPadOS and macOS alike:

- Layout is a 1024x1024 px square. The system masks it to a rounded rectangle; do not draw the mask or the corner yourself.
- Layered, built in Icon Composer, vector layers preferred.
- Six appearances: default, dark, clear light, clear dark, tinted light, tinted dark. Keep the same features in all of them.
- Simple, filled, overlapping shapes with clear edges. No baked-in highlights, shadows, bevels or blurs; the system adds them.
- No photos, no replicas of UI components, no Apple hardware.
- No SF Symbols or look-alikes.

For Doot: concept 1 in PLAN.md (a bead landing in a tray) fits. See the checklist for concepts 2 and 3.

### 15. Checklist: what breaks the HIG, and the fix

Audited: PLAN.md (647 lines) and all 16 canvas frames as they stood at the end of 2026-12-10. Both changed during the day. Severity: **Must** breaks a stated rule; **Should** departs from a preference; **Note** is fine but needs care when built.

Already fixed by the other agent since my first read, so not listed: the toolbar and window title, the floating "+" button, off-scale type sizes (14 and 20), 36 pt rows, the lit Settings window buttons, the failing tertiary grey, and the mini month grid (removed from scope and from the frames).

**Mockups**

| # | Where | Problem | HIG page | Fix | |
|---|---|---|---|---|---|
| 1 | Status menu frame | The context menu shows shortcuts ("P", "Space", "⌫"). | Context menus | Remove them. Shortcuts go in the menu bar, the shortcuts window and tooltips. | Must |
| 2 | Status menu frame | "Open Link" is offered on a task with no link. | Context menus | Hide context menu items that do not apply. (In the menu bar, disable them instead.) | Must |
| 3 | Settings frame | Title reads "Settings". | Settings | With one pane the title is "Doot Settings". | Must |
| 4 | All rows; capture and card chips | Status circle is drawn as a 16 px button; the chip "x" is 12 px. | Accessibility | Keep the glyph size; give each a hit area of at least 20x20 pt. | Must |
| 5 | In-progress glyph, light mode | Amber #E5A000 on white is 2.2:1. | Accessibility, Color | System orange in the app, with the half-filled shape as the real signal. Never set text in this amber. | Should |
| 6 | Done glyph, light mode | Green #2FA45F on white is 3.2:1. | Accessibility | Fine as a glyph, fails as text. Do not colour text with it. | Note |
| 7 | Sidebar | Selected row is a fixed lilac #E6E6FA. | Color, Sidebars | The system draws sidebar selection and follows the user's accent colour. Do not set it. | Note |
| 8 | Date popover frame | Calendar and glass are drawn by hand. | Standard controls, Materials | System popover and system graphical `DatePicker`, as PLAN.md 8.5 says. Ship the calendar only if it works from the keyboard. | Note |
| 9 | Task card frame | The card dims the rest of the list, which makes it a mode. | Standard controls | Leave by `Esc`, `⌘↩` or a click outside, always keeping changes. Give status, date and link menu commands so the chips are not the only route. | Should |
| 10 | Capture frames | Panel has no title bar and takes typed text. | Panels | Deliberate; see section 5. Give it an accessibility title. Use system glass, not the drawn white-at-82%. | Note |
| 11 | Overdue header | "Reschedule" is a button in the content. | The menu bar | Keep it, and add Task > Reschedule Overdue `⇧⌘R`. | Note |

Checked and fine in the current frames: type sizes (22, 17, 15, 13, 12, 11, 10; all on the macOS scale), 28 pt rows, text greys (#5C5C61 is 6.7:1 and #707075 is 4.9:1 on white; #AEAEB2 is 7.5:1 on the dark background), accent indigo as text (5.4:1), overdue red (4.8:1 light, 6.0:1 dark), the reduced-motion rule, labelled status and toolbar buttons, dimmed Settings window buttons, no in-app appearance switch.

**PLAN.md**

| # | Where | Problem | HIG page | Fix | |
|---|---|---|---|---|---|
| 12 | 8.2, 8.5 | Shortcuts are listed but no menu bar is specified. The HIG wants every command, toolbar item and context menu item in the menu bar. | The menu bar, Toolbars, Context menus | Adopt the menu table in section 3. | Must |
| 13 | 3.4, 8.2 | In progress and Todo can only be set by `P`, Space or right-click. | The menu bar | Task > Mark as In Progress `⇧⌘K` and Mark as Todo `⌥⌘K`, beside Mark as Done `⌘K`. | Must |
| 14 | 8.2 | `⌘S` for "set date" redefines Save. | Keyboards | Decided: `⇧⌘D`. | Done |
| 15 | 9.2, frame 12 | Settings title bar text is "Settings". | Settings | "Doot Settings". | Must |
| 16 | 9.1 status glyphs | 16 px status glyph with no stated hit area. | Accessibility | State a 20x20 pt minimum hit area for the circle and the chip "x". | Must |
| 17 | 8.5 | "28 pt rows in the list and the sidebar" as a fixed number. | Sidebars | Fine for the list. The sidebar's row height follows the system sidebar size setting; do not fix it. | Note |
| 18 | 9.1 colour and panel specs | Hexes for status colours, accent and the panel background. | Color, Materials | 8.5 already says these are stand-ins. Say so in 9.1 as well, so nobody builds from the hexes. | Note |
| 19 | 7, 14 | Default hotkey `⌃⌥Space` may be the system's "next input source". | Keyboards | Verify in M3; keep the recorder's conflict warning on. | Should |
| 20 | 11, icon concept 3 | A "P" whose bowl is the in-progress status glyph: a replica of a UI component, and close to the SF Symbol `circle.lefthalf.filled`. | App icons, SF Symbols | Drop it, or draw a bowl that does not read as the symbol. | Must |
| 21 | 11, icon concept 2 | A checkmark with impact lines. Thin lines do not take the glass effect, and the check must not be the SF Symbol. | App icons | Use concept 1. If concept 2 is kept, draw the check as one bold filled shape and drop the lines. | Should |
| 22 | 11 | Lists four icon appearances. | App icons | Six: default, dark, clear light, clear dark, tinted light, tinted dark. | Note |
| 23 | 4 | Drag and drop parked. | Drag and drop | See section 12. Scope add, user decides. | Should |
| 24 | 13, milestone 6 | No step for testing Increase Contrast, Reduce Transparency, Full Keyboard Access, or the keyboard-only pass. | Accessibility | Add all four to the M6 polish pass. | Should |
| 25 | 8.2 | "Cmd-Return or Esc closes" the card, with no word on whether `Esc` keeps changes. In the capture panel `Esc` discards. | Popovers (save work on dismissal) | State it: in the card both keep changes and `⌘Z` reverts; in the panel `Esc` discards. | Should |

---

## Part 4: Search

Written 2026-12-10, after M4. It replaces the "Filter" that Parts 2 and 3 pencilled in for `⌘F`; their rows now point here. Evidence is marked as in the header: **Mobbin** screens I looked at (iOS and web only, no Mac screens), **Docs** fetched today, **SDK** read from the macOS 27.2 SDK's SwiftUI interface on this Mac, and **Verify** for behaviour nobody has tried in a build.

### 1. Findings per app

| App | What it does | Evidence |
|---|---|---|
| Things 3 | Quick Find is a popover over the app. On the Mac it opens when you start typing anywhere, or with `⌘F`. Before typing it lists recent lists. It first looks only at the names of to-dos, projects, areas and tags; "Continue Search" at the bottom widens it to notes, checklists and the Logbook (completed items), and shows the results as a full list. Results are flat, one row per item, with the project under the title. No match highlighting. How results are grouped and what Return does on the Mac: not stated in the docs. | Mobbin (iOS): [empty, recents](https://mobbin.com/screens/11cbf594-7611-4e8a-9cc4-4026e19cfab7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [results](https://mobbin.com/screens/76472e07-3c4e-41b7-bc4b-022c83679aac?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [results and Continue Search](https://mobbin.com/screens/02e1da7a-6830-4409-9b9d-8d6fd081c567?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [continued search](https://mobbin.com/screens/8c9a7584-3354-4292-804e-7ae95b2db973?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). Docs: support article and the Quick Find blog post. |
| Linear | Two searches. `/` searches the whole workspace and shows results as a full page in the content area: a flat list, matched words in bold, open issues ranked first, "then backlog, completed, canceled, and archived". `⌘F` searches titles in the current view and "acts more like a temporary filter"; `Esc` clears it. No results is one centred line: No results found for "designnn". | Mobbin (web): [results](https://mobbin.com/screens/a2f96ae5-202c-4747-a959-d33d7e5c0f72?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [no results](https://mobbin.com/screens/d0b98680-66e2-47d4-9dc4-28bc9450c27f?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). Docs: linear.app/docs/search. |
| Todoist | Global. Results replace the content area under a title, Results for “design”, as ordinary task rows: completed tasks are in the same list, struck through, and each row names its project at the right. No highlighting. No matches: an illustration, No matches for “design”, and a button. | Mobbin (web): [results](https://mobbin.com/screens/9fc985a5-912a-46d2-b393-f97de68ab1d1?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [no matches](https://mobbin.com/screens/90db1387-baf2-4a16-871a-2cba582488e7?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). |
| Apple Mail | Global by default with a two-way scope control, All Mailboxes / Current Mailbox. Results in "Top Hits" and "More Results"; matches highlighted with a yellow tint. | Mobbin (iOS): [results with scope](https://mobbin.com/screens/06e4b666-5a42-46ac-a81c-46284af453ed?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [top hits and suggestions](https://mobbin.com/screens/9ff5721a-3b4f-4ffe-a493-7439d47f275e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). |
| Apple Notes | Global. Sections with a count each ("Top Hits, 2 Found"); an empty section says "None Found". Matched letters are in the accent colour. Each row names its folder. Before typing: suggested filters, which become tokens. | Mobbin (iOS): [results](https://mobbin.com/screens/ca54b1e8-ee71-4e56-9920-5ee2b0eada1a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [token](https://mobbin.com/screens/40d96c08-33ce-4a02-8b0e-4c1680fd92b4?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [before typing](https://mobbin.com/screens/02a6dff9-2bf0-4988-af23-92ab54890db5?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). |
| Raycast | The field is the window; results sit under it in short labelled sections with the first row selected, so Return always has a target. | Mobbin (iOS): [results](https://mobbin.com/screens/4745df25-0edd-401c-9058-ee79fb1c9d98?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). |
| Evernote (tasks) | Not on the list, but the plainest no-results state found for a task list: an icon, "No tasks found", "Try using a different keyword." | Mobbin (web): [no tasks found](https://mobbin.com/screens/d3d00808-e69c-4b87-88dd-3c1e5484fb81?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). |
| TickTick, Apple Reminders | Not on Mobbin on either platform (the searches returned other products), so nothing is cited. | n/a |

Apple's HIG, "Search fields" (Docs):

- "Put a search field at the trailing side of the toolbar for many common uses", particularly in "apps with split views" such as Mail and Notes, and "if results appear in the detail view".
- "If possible, start search immediately when a person types."
- "Default to a broader scope and let people refine it as they need."
- "Use placeholder text to help people know what they can search for."
- "Simplify search results. Provide the most relevant search results first."
- Search at the top of the sidebar is for filtering the sidebar itself, which Doot's four fixed rows do not need.

What the apps agree on: search is global (only Linear also has a filter of the view, and it is the lesser of its two); results take over the content area or sit in a popover over it; each item appears once and says where it lives; open items come before completed ones; results update as you type; no results is one plain line.

### 2. Recommendation

**One global search in the toolbar's search field. While the field has text, the list shows the matching tasks from everywhere, each once; clearing it brings the view back.**

| Question | Answer | Why |
|---|---|---|
| Filter of the view, or global? | Global: every task, Done included. | The question search answers is "where is that task?", and a filter makes you pick the view first. When this was written the seven views overlapped and a task due after next month was in none; since M4.5 (Part 6) every task has one home, which makes "where it lives" on a result row exact. A view rarely has more than a screen of rows, so filtering one saves nothing. |
| Field, overlay or type-to-search? | The system toolbar search field (`.searchable`). | It is the HIG's placement for a split-view app, and it comes with the look, the clear button, the VoiceOver role and the glass. A Quick Find overlay is a second window to build and Things needs it to jump between dozens of lists; Doot has `⌘1`–`⌘4`, and PLAN already skips Quick Find, Type Travel and the command palette. Type-to-search cannot work: Space, `P`, `T`, `D`, `O`, `J`, `K` are commands on the list. |
| What matches? | The title and the link (the whole URL, so the host too). Every word typed must be found in one or the other; case and diacritics are ignored ("resume" finds "Update résumé"); a word matches anywhere, not only at the start ("new" finds "renewal"). | It is what a row shows plus the link behind it, and one `range(of:options:)` call. |
| Dates like "fri"? | No. | Dates are what the views are for, and "fri" or "mar" would turn up tasks whose titles do not contain what was typed. |
| Operators, saved searches, scopes, recents, suggestions? | None. | Status and date are what the views already sort by. |
| Grouping, given that views overlap? | A flat list, not grouped by view, so nothing appears twice (duplicate IDs also break `List` selection, Part 2, 7). Live tasks first, with no header, in the usual order (by due date, undated last). Then a "Done" header and the tasks completed before today, newest first. A task completed today stays in the first group, struck through, by the same rule that keeps it in place in the time views (`ListRules.isVisible`), so Space does not make the row jump. | Linear's order (open first), Todoist's rows. |
| Where does a result live? | The row says so at the right, in the metadata style: the due text on every row ("2d late", "Today", "Sat", "Mon 4 Jan"), "Inbox" for a task with no date ("Inbox" or "Anytime" since 1.1, 2026-12-14), and the completion day on rows under Done. | No day headers here, so the row carries the date. A view is only a date range, so the date is the location. |
| What can you do with a result? | Everything. Results are the ordinary task list: Return opens the card in place, Space, `P`, `T`, `D`, `O`, `⌘K`, `⇧⌘D`, `⌘⌫` and undo all work, on one row or several. | No second kind of row to build or learn. See section 6 for the alternative. |
| Empty field? | Nothing changes: the current view stays as it is until the first character. | No recents or suggestions to maintain. |
| No results? | The system's `ContentUnavailableView.search(text:)`: a magnifying glass, No Results for “dentsit”, "Check the spelling or try a new search." No button. | Localised and already HIG. There is nothing wider to offer: the search was already global. |
| Highlighting? | The matched letters of the title, and of the host when it matched, are semibold. No accent colour, no background. On a struck-through Done row they are also one step darker (secondary, not tertiary, grey) so the weight shows. A match in the rest of the URL shows no highlight. | Works on a selected (accent-filled) row, in dark, with Increase Contrast and without colour vision. Linear does the same. |
| Window while searching? | Toolbar title "Search", subtitle "4 results" or "No results". No sidebar row is selected. No "+ New task" row. | The results belong to no view, and the sidebar should not say they do. |

Placeholder: "Search all tasks". Menu: Edit > Find > Search `⌘F` (was "Filter").

Not added, each one line to add if it is missed: `/` as a bare-key alias for `⌘F` on the list (free: `?` is Shift-`/`); `↑` from the first result back to the field (`⌘F` does it); "Show in View" on a result.

### 3. Keyboard map additions

Scope S = the search field has focus. Results are the task list, so scope L applies to them unchanged.

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Search | `⌘F` | M | Edit > Find > Search. Focuses the field and selects its text. With a card open, closes the card first (changes kept). Replaces "Filter tasks". |
| Search as you type | text | S | Results replace the list at the first character. The first result is selected, not focused. |
| Into the results | `↓` or Return (Tab too, since lists are in the default Tab loop) | S | Focus moves to the list on the selected result. With no results, nothing happens. |
| Back to the field | `⌘F` | L | The text is selected, so typing starts a new search. |
| Leave search | `Esc` | S, and L while results show | Clears the field and returns focus to the list, in the view and on the row from before the search. With a card open, `Esc` closes the card first, as everywhere. |
| Leave search for a view | `⌘1`–`⌘4` (`⌘1`–`⌘7` since 1.1), `⌘}`, `⌘{`, or the sidebar | M | Clears the field and shows that view. `⌘}` and `⌘{` count from the view shown before the search. |
| New task | `⌘N` | M | Clears the field, then adds in the view shown before the search. |

Clashes, checked against the Part 2 map and its list of reserved system shortcuts (Part 2, section 7): `⌘F` was already reserved for this command and is used nowhere else; `⌃⌘F` (full screen) is untouched; `⌘G`, `⌥⌘F` and `/` stay unbound. Return, `↓`, Tab and `Esc` in the field are text-field keys handled by the field, not menu equivalents. In the capture panel `⌘F` is swallowed like every other main-window command (DECISIONS M3). With a card open, `⌘F` closes it first; while the date popover is open the command is off, like Edit > Delete and the Task items (DECISIONS M2 fixes). The bare keys never fire in the field, by the existing rule that they run only when the list is the focused region.

### 4. Focus rules

These rows extend the table in Part 2, section 3. "The row selected before filtering" there is the last row here.

| Moment | Focus | Selection |
|---|---|---|
| `⌘F` | Search field, text selected | Unchanged. |
| Text typed or changed | Stays in the field | The first result. |
| `↓`, Return or Tab in the field | List | The selected result. |
| A command changes a result (status, date, title) | List | Stays on the task while it still matches. A task completed today stays in place. If an edited title no longer matches, the row leaves when the card closes and the next row is selected (else the previous). |
| Delete the last result | List region | None; the no-results state shows. |
| Field emptied with `⌫` | Stays in the field | The view from before the search returns, with its own remembered row. |
| `Esc` in the field or the results | List | The view and row from before the search. |
| `⌘1`–`⌘4` (`⌘1`–`⌘7` since 1.1), `⌘}`, `⌘{` during a search | List | That view's remembered row; the field is cleared. |
| Sidebar click or arrows during a search | Sidebar | Same; the field is cleared. |
| Undo during a search | List | The changed task if it is among the results; otherwise the field is cleared and the existing rule applies (the first view that shows it). |
| Capture saved from the panel during a search | Unchanged | Unchanged; the new task joins the results if it matches. |

Tab order with Keyboard navigation on stays sidebar, search field, list (Part 2, 6).

### 5. VoiceOver

- The field is the system's search field; the prompt "Search all tasks" is its label.
- Results changing is silent, so post an announcement when the count settles (about half a second after the last keystroke): "4 results", "1 result", "No results". `AccessibilityNotification.Announcement`.
- A result row reads as any row, and always says its date, since no header does: "Renew car insurance, to do, due Saturday". No date reads "in Inbox" (or "in Anytime" since 1.1). Under Done: "Order new keyboard, done, completed Wednesday 9 December".
- The title is one `Text` with attributed runs, so the highlight does not split the row into several elements or change what is read.
- "Done" has the header trait, like every section header.
- The no-results view is one element, read by the system.

### 6. Decision for the user

**What Return does on a result.** The brief for this research asked for "Return opens the task in its view". The default above departs from it: Return opens the card in place, as it does in every list. The brief's behaviour, fully specified so it can be swapped in: Return leaves the search and shows the task in its view (the first view in sidebar order that shows it, `ViewRules.view(showing:)`), selected, focus in the list; a task that no view shows (due after next month) stays in the results and opens in place. The default was chosen because a Doot view is only a date range, which the result row already shows; the views overlap, so "its view" is a tie-break, and a task due after next month has no view to go to; and acting in place lets you work through several results. M6 builds the default unless told otherwise. If the brief's behaviour is wanted it is one more command, "Show in View", and Return can be given to it.

### 7. SwiftUI implementation notes and pitfalls

**The rule, in `DootCore`, with tests before the wiring** (CLAUDE.md, "Testable by default"):

```swift
public enum Search {
    /// The words of a query. Empty means search is off.
    public static func words(_ query: String) -> [String]
    /// Every word is in the title or the link, ignoring case and diacritics.
    public static func matches(_ words: [String], title: String, link: String?) -> Bool
    /// The parts of a title or host to draw semibold.
    public static func ranges(of words: [String], in text: String) -> [Range<String.Index>]
}
// and in ViewRules, beside sections(_:tasks:…):
public static func searchSections(tasks: [TaskInfo], now: Date, calendar: Calendar) -> [ListSection]
```

- `matches` and `ranges` both use `text.range(of: word, options: [.caseInsensitive, .diacriticInsensitive])`, so what is highlighted is what matched. Not `localizedStandardContains`: it follows the user's locale, and the tests pin theirs.
- The link is matched as `url.absoluteString`; the highlight is computed on `ListRules.hostLabel`.
- `searchSections` takes the tasks that matched and returns the live group (`.plain`, sorted with `ListRules.precedes`) and the Done group (a new `ListSection.Kind.done`, by `completedAt`, newest first). The split is `ListRules.isVisible`.
- Tests: "new" finds "renewal"; "resume" finds "résumé"; "acme api" needs both words; a host-only match; a blank query is off; a task completed today is in the first group and one completed yesterday under Done; no task appears twice.

**Wiring**

- `model.query: String`, not saved. `isSearching` is `!Search.words(query).isEmpty`. `MainView` picks `searchSections` or the view's sections; `TaskList`, `TaskRow`, the commands and the selection code do not change.
- `.searchable(text: $model.query, placement: .toolbar, prompt: "Search all tasks")` on the detail column. On macOS the field goes to the trailing end of the toolbar, after New Task.
- `.searchFocused($focus, equals: .search)` with a new `case search` in `MainView.Focus` (SDK: macOS 15 and later). The Part 2 notes called this case `.filter`.
- `⌘F`: a `Button("Search")` with `.keyboardShortcut("f")` in `CommandGroup(replacing: .textEditing)`, the group that holds Edit > Find (**verify** the placement). It bumps a request counter on the model, as `listFocusRequest` does, and `MainView` sets `focus = .search`. A forum thread says `.searchable` adds no `⌘F` on macOS; **verify** on 27 that the system does not add its own Find item beside this one.
- Return in the field: `.onSubmit(of: .search) { focus = .list }`.
- Title and subtitle: `isSearching ? "Search" : model.view.title`, and the result count.
- Sidebar: the selection binding returns `nil` while searching, and setting it clears the query. `⌘1`–`⌘4` (`⌘1`–`⌘7` since 1.1), `⌘}`, `⌘{` and `⌘N` clear it too, in `ListModel`.
- Selection: the model keeps one selected row per view; the search gets its own slot, so leaving the search restores the view's row with no extra code.
- Highlight: build an `AttributedString` from `Search.ranges` and set `.font` to semibold on each range; one `Text`.
- No results: `ContentUnavailableView.search(text: model.query)` as an overlay on the `List`, the way `EmptyState` is, so focus still has the list to rest on.
- "Inbox" and the completion day at the right of a row: `DateRules.dueText` with `headerSaysDate: false` covers dated rows; add the two other cases there, with tests.

**Pitfalls**

- **The toolbar shows a field, not the canvas's magnifying-glass button.** SDK: `SearchToolbarBehavior.minimize` is marked unavailable on macOS, so the system field is always visible. Take the system's behaviour; do not build an expanding button. The two search frames on the canvas draw the field; the older frames still draw the button.
- **`↓` and `Esc` in the field. Verify first.** The field's editor handles both keys itself (`↓` moves the caret, `Esc` clears the text), so `onKeyPress` or `onExitCommand` on the SwiftUI side may never see them. Return (`onSubmit(of: .search)`) and Tab are expected to work, which would keep the results reachable either way; **verify** them too. If `↓` or "`Esc` also returns focus to the list" cannot be had from `.searchable`, the fallback is one `NSViewRepresentable` around `NSSearchField` in a `ToolbarItem`, whose delegate (`control(_:textView:doCommandBy:)`) sees `moveDown:`, `cancelOperation:` and `insertNewline:`. Do not draw a look-alike from a `TextField`.
- **Focus coming back to the field.** Forum threads from macOS 12 to 14 report `.searchable` taking focus back after it was moved (threads 700790, 704767). **Verify** on 27 with drive: `expect focus list` after `↓`, after Return, after `Esc`, and after a status change in the results.
- **`Esc` with an empty field** should do nothing more than return focus to the list. Check that it does not beep.
- **An empty results list may not take focus** (Part 2, 4, the empty-state row). With no results, `↓` and Return stay in the field.
- **Never show a task twice.** The first group and the Done group are disjoint by construction; the test above pins it.
- **Title edits while searching.** Recompute results when the card closes, not on each keystroke in the title, or the open card disappears under the cursor.
- **Window title.** The Window menu and Mission Control show the navigation title, so they will say "Search" during a search. Accepted.

**Performance with thousands of tasks**

- Every task is already in memory: one `@Query` feeds the pure grouping (DECISIONS M2). Search is one more pass over the same array on each keystroke: two short strings per task, one `range(of:)` per word. At 10,000 tasks that is 20,000 short string searches, a few milliseconds by estimate; not measured.
- So: no debounce, no index, no `#Predicate`, no background task. Typing must not lag behind a debounce for a cost this small.
- What will show first is the list diff, since the rows change wholesale on each keystroke. `List` is lazy, so it builds only the rows on screen.
- Leave one check: a `SearchTests` case that builds 10,000 tasks and asserts a search finishes within 50 ms, so a slow rewrite fails the suite.
- `// ponytail: linear scan of every task per keystroke; a #Predicate with localizedStandardContains (SwiftData pushes it to SQLite) if a store ever makes typing lag.`

**Checks to leave behind**

- `SearchTests` in `DootCore`, as listed.
- `scripts/check/search.drive`: `⌘F`, type, `expect view search`, `expect sections`, `↓`, `expect focus list`, Space (row stays), `⌘F`, `Esc`, `expect view today` and the earlier selection; a second run for no results; `⌘3` during a search. Drive needs a step to type into the search field and `expect focus search`.
- The command-table test (Part 2, 7) already covers `⌘F` being unique.

## Part 5: Linear task creation and notes

Written 2026-12-10, after M4. Part 1 covers Linear's command menu and status keys; this part is about creating an issue and its description, and whether Doot should grow a note. PLAN skips notes on purpose ("the link is the note"); nothing here changes that. Evidence is marked as in the header, with one more label: **Mobbin** screens I looked at (web), **Docs** and **Changelog** (Linear's help pages and dated changelog entries, fetched today from linear.app), **Verify** for what neither states or I could not test.

The Mobbin links: [the composer, empty](https://mobbin.com/screens/65487ca3-9cf4-4287-b0cc-2c3e8c6f7f35?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [filled in](https://mobbin.com/screens/6bd32918-97a5-45ec-bd95-efe367207a22?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [with every property set](https://mobbin.com/screens/7d2d62c7-8fb9-40d8-bd36-f1a8ff0a860c?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [its overflow menu with keys](https://mobbin.com/screens/300e39ec-c14d-4fca-a6fa-53f17dc6c80a?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [the list and toast after creating](https://mobbin.com/screens/ab156146-c1ab-4b76-bba9-a4775ec49f79?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [the issue page](https://mobbin.com/screens/f00cc4fb-4083-43fc-a0fb-703a6c4ef771?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [the inline sub-issue composer](https://mobbin.com/screens/953e88d0-de6c-4eaf-9921-cd0c55bb8412?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [Drafts in the sidebar](https://mobbin.com/screens/fd1b4d88-f021-49a3-98af-4cd3a87e1d29?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). Whole flows: [creating an issue](https://mobbin.com/flows/b49200b2-cfac-4c16-aae9-55aecdb91d09?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [creating one with properties and an attachment](https://mobbin.com/flows/3528703d-a543-414c-8f6e-ccf2442bff2f?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), [an issue template](https://mobbin.com/flows/3a6f0093-4b1c-413a-8a11-866fd0ac5867?tab=screens&utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp).

### 1. What Linear does

The composer is a small modal, opened with `C`. Top to bottom: a team crumb, a large title ("Issue title"), a description ("Add description…"), one row of property chips, and a footer with a paperclip, a "Create more" switch and the "Create issue" button (Mobbin: empty, filled in).

| Question | Answer | Evidence |
|---|---|---|
| Title to description | Tab, inferred. The docs never name the key; the only trace is a FAQ about Safari "stealing your focus when hitting tab during issue creation". Return and `↓` are not documented either way. | Docs (creating-issues). **Verify** in the app before quoting Linear as precedent for any one key. |
| Create | `⌘Enter` saves, `⌘⌥Enter` saves and opens the issue, `⌘⇧Enter` saves and starts another. Plain Return in the description is a new line, since it is a multi-line editor; what it does in the title is not documented. | Changelog 2021-03-10. The docs still name `⌘⇧Enter` (assigning-issues). |
| Properties by keyboard | Each chip is a menu with its own shortcut, usable without leaving the text: Control-Shift plus a letter in the 2021 list (team, status, assignee, labels, project), and today's overflow menu shows "Set due date… ⇧D", "Link to URL… Ctrl L", "Add sub-issue ⌘⇧O". The exact letters have changed since 2021 and the 2021 list repeats some, so the pattern is the finding, not the letters. Every chip is a placeholder until set ("Priority", "Assignee"). | Changelog 2021-03-10; Mobbin (overflow menu). |
| Pasting a link | Into the description it becomes a link; for a supported service a small paste menu offers a preview, and "Keep as link" or Esc declines. Selected text plus `⌘K` makes a link. A link can also be attached to the issue as a property ("Link to URL…"), shown under "Links" on the issue page, separate from the description. | Docs (editor); Mobbin (overflow menu, flow 2). |
| Pasting an image | It goes into the description. Media pasted into the title is moved to the description, because a title cannot hold it (**Verify**: this is from a search summary of a changelog entry I did not open). Images can also be dropped in and resized. | Changelog 2024-04-24 for dropping and resizing. |
| Create more | A switch in the footer. On, the modal stays open after each create, and "any issue fields applied such as labels or projects will carry over to the newly created issues". `⌘⇧Enter` does the same once, "with the same assignee". After a create, a toast says "Issue created" with the issue's name and "View issue". | Changelog 2021-03-10; Docs (assigning-issues); Mobbin (toast). |
| Drafts | Two kinds. Navigating away hides the modal and keeps a temporary draft, local to that client, restored the next time you press `C`. Esc or the close button asks whether to save a draft; a saved draft keeps "title, description and properties", syncs across devices, lives on a Drafts page and is deleted after 6 months. The composer also has a "Save as draft" button. | Docs (creating-issues); Changelog 2023-05-11; Mobbin (composer, Drafts in the sidebar). |
| Markdown in the description | Nearly all of it, converted to rich text as you type or paste: bold, italic, strikethrough, underline, inline code, headings 1 to 4, bulleted and numbered lists, checklists, links, quotes, code blocks, tables, dividers, collapsible sections, Mermaid diagrams, mentions, dates, emoji, and attached files and media through `/`. It is a document editor with its own shortcut set (`⌘B`, `⌘⇧7`, `⌘⇧\` and a dozen more). | Docs (editor); Mobbin (template flow shows headings and checklists). |
| A long description in lists | Not shown, and not hinted at. A list row has no description glyph: the row for an issue created with a description looks like every other row, and "description" is not among the display properties a list can show. You open the issue to find out. On the issue page the description sits under the title and is edited in place by clicking it. | Mobbin (list after creating, issue page); Docs (display-options, creating-issues). |

What this adds up to: Linear's capture is two text fields and a row of chips, which is the shape Doot's panel already has minus the second field. The parts that make it heavy (the editor, drafts that sync, a toggle, placeholder chips) all serve a team tracker where the issue is the document. In Doot the document is on the other end of the link.

### 2. Should Doot have a note

The case for one is the task with no link. "The link is the note" holds for a Linear or Basecamp item. It does not hold for "Call the plumber", where the phone number and the quote reference have nowhere to go but the title, and a 28 pt row truncates a long title. The case against is PLAN's: a notes field turns the card into an editor.

| | A. No notes (today) | B. One plain-text note | C. Richer (markdown, checklists, images, live links) |
|---|---|---|---|
| Model | Nothing. | One field, `note: String`, default empty. A new property with a default is a lightweight SwiftData migration (**verify** with the two-run store check from M0). | Attributed text or markdown source, plus file storage for images. |
| UI | Nothing. | The card gains a text area under the title (placeholder "Notes"). The panel gains the same area, hidden until asked for, and grows when it opens. A row with a note shows one small grey glyph. | An editor: rendering, a formatting bar or slash menu, attachments, link previews. |
| Keyboard | Nothing. | Three additions and one changed meaning of Return, all inside the note (section 3). No new menu command. | The editor's own shortcut set (`⌘B`, `⌘I`, `⌘K` for links, which is Mark as Done in Doot). |
| Search | Title and link (Part 4). | The note joins them: one more string in the same match. A note-only match shows the glyph and no bold letters, the gap Part 4 already accepts for the rest of a URL. | Search has to ignore markup, and checklists raise "search inside items". |
| Also touches | n/a | Undo (free, same as the title), VoiceOver ("has note"), two check scripts, canvas. About one day. | Days, and it reopens Checklists, which PLAN also skips. |
| Risk | Context for link-less tasks ends up in long titles. | The card becomes somewhere people write. Kept in check by plain text only: no formatting, no clickable links, no images. | It is the editor PLAN said no to. |

**Recommendation: B. Scope add, user decides.** Until the user says yes, A stands and nothing is built. B is the smallest thing that fixes the link-less task, and it is one string. C is rejected: every piece of it (formatting, checklists, attachments) is already on PLAN's skipped list for a reason that still holds.

If B is too much, the half that matters is the card: a note in the card only, not in the capture panel, costs no capture keys at all (the panel stays one line and Return keeps saving) and loses only notes at capture time.

What B is, exactly:

- **Plain text.** No markdown, no styled runs, no images. A pasted image is refused. A pasted URL stays text and is not clickable; the task's one link is still the link chip.
- **In the card:** under the title, 13 pt secondary text, placeholder "Notes" when empty, growing to about six lines and then scrolling.
- **In the panel:** hidden until Tab. An empty note closes again on `⌫` or `⇧Tab`, so the panel looks as it does today unless you ask.
- **In a row:** a note glyph (SF Symbols `note.text`) in the metadata group, before the host. No preview text. This is borrowed from Things, which shows a small glyph for a note (PLAN, "Restraint in a row"); Linear shows nothing.
- **Search** matches it (PLAN 8.2.1 "Matching" would gain "and the note").
- **`⌘C`** on a row stays title and link.
- **A title is still required.** In the panel, `⌘↩` or `⇧⌘↩` with a note and no title beeps and moves focus to the title; nothing is saved and nothing is lost. In the card, a new task with a note and no title is discarded on close, as an empty new task is today, and `⌘Z` brings it back.

### 3. Keyboard map additions for B

Scopes as in Part 2: C = capture panel, E = a task open as a card. "Note" below means the note field has focus.

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Title to note | `Tab` or `↓` | C, E | In C it opens the note area. The note is the next key view after the title, so the same key works with Keyboard navigation on. `↓` (added 2026-12-10, user report) puts the cursor at the start of the note; the title is one line, so `↓` had nothing to do there. With the title focused the footer says "↓ Note". |
| Note to title | `⇧Tab`, or `↑` on the note's first line | C, E | In C, `⌫` in an empty note does the same and closes the area. `↑` counts the first line as drawn (a wrapped line below it moves up inside the note) and puts the cursor at the end of the title. |
| New line | Return (`⇧Return` too) | Note | As in every multi-line editor, Things' notes and Linear's description included. |
| Save and close | `⌘↩` | C | From the note, and from the title as an alias, so one key always saves. Plain Return still saves from the title. |
| Save and add another | `⇧⌘↩` | C | From the note, and from the title as an alias. `⇧Return` still does it from the title. |
| Close the card | `⌘↩` or `Esc` | E | Unchanged. Plain Return closes from the title only (the Part 2 suggestion). |
| Discard | `Esc` | C | Unchanged: discards the title and the note. |

Clashes, checked against the Part 2 and Part 4 maps:

- **Tab.** Bound only in scope M (list ↔ sidebar). In C nothing uses it. In E the title is the only text field and the chips are buttons, which Tab skips by default, so Tab is free there. **Verify** in a build that Tab from an open card's title does not escape to the sidebar today; with the note as the next key view it cannot.
- **`↓` and `↑`** (added 2026-12-10). In the title `↓` only moved the cursor to the end, and `↑` in the note only moves up a line, except on the first line, where it moved to the start. The list's `↑` `↓` (Part 2, 2) act only when the list has focus, the search field's `↓` only in the search field, and the date popover's `↓` only in its own field, so none of them can see these. `⇧↓`, `⌥↓` and `⌘↓` are other text commands (select, end of paragraph, end of text) and stay in the field.
- **Return.** Its meaning now depends on the field: save or close in the title, new line in the note. This is the one real cost. The footer says so: with the note focused the hints read "⌘↩ Save · ⇧⌘↩ Save and add another · ⇧⇥ Title · Esc Discard".
- **`⇧Return`.** Save and add another in the title, a line break in the note. Not a clash in either field, but the reason `⇧⌘↩` exists.
- **`⌘↩`.** Already "close and keep" in E; new in C with the same sense (commit), and the same key Linear uses. `CapturePanel.performKeyEquivalent` swallows every Command key but six (DECISIONS M3), so `⌘↩` and `⇧⌘↩` must be added to what it lets through.
- **`⌫` at the start of a field.** In the title it still removes the last chip. In the note it does nothing unless the note is empty.
- **Esc** in C discards more than before. See steal 5 below for the cheap guard.
- **Bare keys** (Space, `P`, `T`, `D`, `O`, `J`, `K`) stay off, as in any text field. The Task menu commands (`⌘K`, `⇧⌘D`, `⌘T`, `⌘O`) keep working from the note as they do from the title.
- **`⌘F`** with a card open closes the card first (Part 4); the note is saved with it.

Implementation, one line each. From memory, `TextField(axis: .vertical)` submits on Return and takes `⌥Return` for a new line (**verify**); if so it is the wrong way round for this map, and the note should be a `TextEditor`, or handle `onKeyPress(.return)` to insert the line break (**verify** on macOS 27). Trim the note on save; a whitespace-only note is no note. The search haystack is `title`, `url`, `note`.

### 4. Worth stealing at no feature cost

None of these needs B.

1. **`⌘↩` saves from the panel.** Linear's create key and already Doot's "close the card" key. As an alias for Return in the title it costs one line in the panel's key filter and makes "⌘↩ means done" true everywhere.
2. **Save and add another keeps the date.** Linear carries properties over to the next issue. In Doot, `⇧Return` would clear the title and the link and leave the date chip, so "three things for Friday" is typed once. The chip stays visible and `⌫` removes it. A behaviour change to an M3 decision ("field clears"), so the user should agree.
3. **Say what was added.** Linear's toast names the issue just created. After `⇧Return` the field empties and nothing confirms the save; one footer line for a second or two ("Added: Call the plumber") and the same text as a VoiceOver announcement closes that gap. No "View" link.
4. **A paste lands where it belongs, not where the cursor is.** Linear moves media pasted into the title to the description. Doot already does this for a link (it becomes the chip). PLAN sections 4 and 5 do not say what a mixed paste does; give M5 the same rule: text with a URL in it puts the URL in the chip and the rest in the title.
5. **Hidden is not discarded.** Linear treats navigating away (keeps a draft, says nothing) differently from Esc (asks). Doot discards on both: the panel closes when it loses key (PLAN section 7). Keeping the text in memory when the panel loses key, and restoring it on the next open, costs a few lines and no UI; Esc still discards. This reverses the M3 check "resign discards", so the user should agree. It matters more if B is adopted, because there is more to lose.

Not worth taking: the "Create more" switch (`⇧Return` is the same thing without state), saved drafts and a Drafts page (an unfinished Doot task is just a task in Inbox), placeholder chips for unset properties (PLAN: nothing in a row that the task does not have), templates, and the paste menu for link previews.

### 5. Decision for the user

**Add a plain-text note to tasks (option B)?** Recommended: yes, as specified in sections 2 and 3, at about one day, built with the M6 polish. If the answer is no, nothing changes and option A stands. If the answer is "smaller", take the card-only cut. Canvas frames for B: "Proposed: capture with a note" and "Proposed: card with a note".

Two smaller questions ride along, each defaulting to no change: steal 2 (`⇧Return` keeps the date) and steal 5 (losing key keeps the text).

---

## Part 6: Dated vs undated tasks

Written 2026-12-10, after the user tried the M4 build and said: "tasks with due date and no due date ... right now they are appearing everywhere." It asks where a task should show, and recommends one change to PLAN 3.4. The user decided yes on 2026-12-10; it was built as milestone 4.5 (DECISIONS) and PLAN 3.4 now states it. Evidence is marked as in the header: **Mobbin** screens I looked at (iOS and web only), **Docs** fetched today, and **Unconfirmed** where I could not find a primary source today.

### 1. Root cause in Doot today

Read from `ViewRules.sections` in `packages/DootCore/Sources/DootCore/Views.swift` (the app's `ListModel.sections` adds nothing on top) and checked against `make snapshots` (seed data, today is Thu 10 Dec, weeks start on Monday). Where the seed's tasks show:

| Task | State | Sidebar views that show it |
|---|---|---|
| Send November invoice | due today | Today, This Week, This Month (3) |
| ENG-482 Fix webhook retry | In progress, due today | Today, This Week, This Month (3) |
| Reply to landlord | overdue, due Tue 8 | Today (Overdue), This Week, This Month (3) |
| Book dentist | done today, due today | Today, This Week, This Month, Done (4) |
| Draft Q1 plan | due Fri 11 | This Week, This Month (2) |
| Follow up on API thread | due Mon 14 | Next Week, This Month (2) |
| Back up laptop | due Thu 31 | This Month (1) |
| Renew domain name | due 4 Jan | Next Month (1) |
| Call the bank | no date | Inbox (1) |
| anything due after January | | none (0) |

The sidebar badges add up to 3 + 4 + 6 + 3 + 11 + 2 = 29 for 16 open tasks. The five time views alone show 26 badges for 13 dated tasks: each dated task is counted twice on average.

Four rules cause it, in order of weight:

1. **The ranges are nested** (question 7). Today is inside This Week, and both weeks are mostly inside This Month. Every task due this week shows two or three times. This is most of the noise.
2. **Overdue is repeated.** An overdue task is in Today's Overdue section and again, in red, on its own day in This Week and This Month.
3. **In progress is added to Today "as well as" its normal place** (question 6). The In progress section has no date filter. A task due next Friday that you start shows in Today and in its week and month. An undated task that you start shows in Inbox and in Today. This is the only way an undated task reaches a time view, so it is the "no due date" half of the complaint. The seed's one In progress task is due today, so the snapshots do not show this case; it comes from the code.
4. **Done stays in place in every view** (question 8). A task finished today stays, dimmed, in each view that showed it, and is also in Done.

Two things are not causes. Inbox is strict: it only ever holds undated tasks. And inside one view a task shows once (`aTaskAppearsOnceInToday` tests it).

The opposite fault sits beside these: a task due after next month is in no view at all. Search is the only way back to it.

### 2. What other apps do

| App | Undated tasks | Today | Future dated tasks | Same task in two system views? |
|---|---|---|---|---|
| **Things 3** | Inbox until filed, then Anytime or Someday | Start date today, deadline today, and what you starred | One **Upcoming** list, starting tomorrow | Barely: Today's items also show in Anytime with a star. Anytime, Upcoming and Someday are "mutually exclusive" |
| **Todoist** | In their project or the Inbox; "only tasks with a date appear in Today and Upcoming" | Overdue section with Reschedule, then today | One **Upcoming** list by day, up to two years ahead | Yes: Upcoming starts with today, and every dated task is also in its project |
| **TickTick** | Inbox or a list | Overdue (with Postpone), then Today | **Unconfirmed**: smart lists Tomorrow and Next 7 Days, as I remember the app | **Unconfirmed**: the smart lists are filters over the lists, so probably yes |
| **Apple Reminders** | In their list only | Due today plus overdue | One **Scheduled** list, in sections by date | Yes: Today is a slice of Scheduled, and All shows everything |
| **Linear** | Everything; dates are optional | No such view | None. My Issues is grouped by focus and status, "started issues showing first" | No: one list |
| **Akiflow, Sunsama** | Inbox (Akiflow), backlog (Sunsama) | The planned day | Akiflow has Upcoming | **Unconfirmed**: only reviews found |

Evidence:

- **Things 3.** **Mobbin:** the list of lists is [Inbox, Today, Upcoming, Anytime, Someday, Logbook](https://mobbin.com/screens/f71276dd-48af-4fb8-b622-a177154050ff?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), with a count on Today only. [Today](https://mobbin.com/screens/feadd020-045b-477e-b54f-d4c405995a58?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) is one flat list; a deadline is a small flag at the right ("4d left", "today"). A to-do carries [a When date and a separate Deadline](https://mobbin.com/screens/ff5ef47a-ab1f-4138-812c-f0169388180c?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). In a project, future to-dos sit under [one "Upcoming" header with the day as a chip on the row](https://mobbin.com/screens/f16197bf-3c84-4272-8f80-fa8c7c03a2aa?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) ("Fri"), not under a header per day. **Docs:** "At the top of Upcoming, you'll see the next seven days listed separately, starting with tomorrow"; "Once their start date arrives, the inactive to-dos from Upcoming transform into actionable items in Today"; a to-do leaves the Inbox when it gets a list or a date. **Unconfirmed:** how Upcoming groups beyond the seven days (as I remember the Mac app: the rest of the month, then one section per month, then per year; no doc found today).
- **Todoist.** **Mobbin:** the sidebar is [Inbox, Today, Upcoming](https://mobbin.com/screens/858c686b-66b3-4283-8f26-4a6f82b45b7b?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), and Today opens with an Overdue section and a Reschedule action, the layout Doot already has. [Upcoming](https://mobbin.com/screens/5ca3c265-833c-43ad-9de8-7d8dfed6e7fd?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) is one scrolling list with a header per day, the first being today. **Docs:** "A task added without a date won't show up in either view."
- **TickTick.** **Mobbin (iOS):** [Today](https://mobbin.com/screens/f5a31490-a933-426d-98d2-00db05c9f458?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) has an Overdue card with Postpone, then a Today card; each row has its date at the right. No Mobbin screen of the smart-list sidebar or Next 7 Days came back, and the help centre page I reached did not cover them.
- **Apple Reminders.** Not on Mobbin (the search returned other apps). **Docs:** "The Today Smart List shows reminders that are due today and reminders that are overdue"; "The Scheduled Smart List shows reminders that have a due date specified", in sections by date; "The All Smart List shows all reminders in all accounts".
- **Linear.** **Mobbin:** issues are [grouped by status, In Progress first](https://mobbin.com/screens/ef923b0e-9a40-4fdd-80f2-f3aafb4f36ce?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp), and a due date is [one more value at the right of the row](https://mobbin.com/screens/d4e0a8da-a387-49c7-8940-b64521bd3809?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp). **Docs:** My Issues, quoted in the table.
- **Akiflow, Sunsama.** Not on Mobbin, web or iOS. Akiflow's own migration guide calls the Inbox the list of unscheduled tasks; a review lists Inbox, Today, Upcoming, Someday, All Tasks. Sunsama describes a daily list drawn from a backlog.
- **Two more from Mobbin.** Basecamp's "Assigned to me" [splits dated from undated with a tab](https://mobbin.com/screens/fe8c92bf-f0ef-46a5-a006-3f4b92a7be23?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp) ("My assignments with dates") and heads the group "Due later this week". folk's task page is [one list in three groups](https://mobbin.com/screens/d04818db-6f67-4b1d-801e-2a035637ae3e?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp): Today, Upcoming, Done.

Answers to the four questions:

1. **One place, or filters?** Mostly filters: Todoist, TickTick and Reminders all show a dated task in more than one place. But the second place is its project or an "All" list. None of them puts a task in several *time* views of the same kind. Things comes closest to one place per task.
2. **Undated tasks** stay out of the date views in every app I could check (Things, Todoist, Reminders). They live in one bucket (Inbox, a list, Anytime).
3. **Future tasks** go in one list: Upcoming (Things, Todoist, Akiflow) or Scheduled (Reminders), grouped by day and then by coarser ranges. No app found gives "this week", "next week", "this month" and "next month" each its own sidebar row.
4. **Overdue** goes to the top of Today, (Todoist, TickTick, Reminders), with a reschedule action in the first two. **In progress** is a status, not a place: Linear sorts started work first inside the one list. No app found shows started work twice.

So the common shape is **Inbox, Today, one future list**. Doot has the first two right. Its five overlapping range rows are the outlier.

### 3. Options

Under any option an open task belongs to one of five ranges, taken in order: This Week (tomorrow to the end of the week), Next Week, This Month (after next week), Next Month (what next week has not taken), Later. A shows the first four as sidebar rows; B shows all five as section headers in one list.

What the disjoint ranges are on four days (weeks start Monday):

| Today | This Week | Next Week | This Month | Next Month |
|---|---|---|---|---|
| Thu 10 Dec | 11–13 Dec | 14–20 Dec | 21–31 Dec | 1–31 Jan |
| Sun 13 Dec | **empty** | 14–20 Dec | 21–31 Dec | 1–31 Jan |
| Thu 24 Dec | 25–27 Dec | 28 Dec – 3 Jan | **empty** | 4–31 Jan |
| Thu 31 Dec | 1–3 Jan | 4–10 Jan | **empty** | 11–31 Jan |

As sidebar rows (A) this reads badly. "This Week" is empty one day in seven and never holds a task due today. "This Month" is empty for the last one to two weeks of every month. "Next Month" does not start on the 1st. On 31 Dec "This Week" holds only January dates. As section headers (B) an empty range is simply not drawn.

| | A. Disjoint ranges | B. Inbox, Today, Upcoming, Done | C. Keep the overlap |
|---|---|---|---|
| **Sidebar** | Same 7 rows; four of them change meaning | 4 rows | Same 7 rows |
| **Where a dated task shows** | One time view | One view | One to three views |
| **Counts** | Add up for dated tasks. Rows often show nothing | Inbox + Today + Upcoming = open tasks. No count per range | Add up to about twice the tasks |
| **`⌘1`–`⌘7`** | Unchanged | `⌘1`–`⌘4`; `⌘5`–`⌘7` freed. The menu is built from `ViewKind.allCases`, so it follows | Unchanged |
| **In progress** | Still doubled unless also changed | Lives in Today only (section 4) | Doubled |
| **Overdue** | Today only: the week and month views start tomorrow | Today only | Today, week and month |
| **Later** (after next month) | Still in no view, or an eighth row | The last section of Upcoming | In no view |
| **"+ New task" date** | This Month has no valid date when its range is empty | Upcoming: tomorrow | As now |
| **Undo to another view** (`view(showing:)`) | Can still be nil | Always finds the task | Can be nil |
| **Search** (Part 4) | Unchanged | Still global. The reason "a task due after next month is in none of them" goes away. "Where it lives" on a result row becomes exact. Question 18's other behaviour (Return shows the task in its view) is always possible. `⌘1`–`⌘7` in the key table become `⌘1`–`⌘4` | Unchanged |
| **`Views.swift`** (183 lines) | About 25 lines: clamp `interval`, `newTaskDue`, `subtitle` | About 50 lines touched, slightly shorter after: `ViewKind` loses four cases, the four range cases in `sections` become one `upcoming` case with a range section kind, `newTaskDue` and `subtitle` shrink | None |
| **App** | None | `MainView.swift` sidebar list and icons, one new section header, due text on Upcoming rows (about 30 lines); `Snapshots.swift` four shots become one; `DriveScript.swift` documents the view names and a six-number `expect counts` | None |
| **Tests** (`ViewRulesTests`, 20 tests) | About 11 rewritten: the seven range tests, overlap, counts, new-task date, subtitles | About 10: the same range tests re-pointed at the sections of Upcoming, plus overlap, counts, `view(showing:)`, new-task date, subtitles, wrap | None |
| **Drive scripts** | 6 with `expect counts`, plus `views.drive` and `new-task-views.drive` | 11 of the 28 check scripts name a week or month view or `⌘3`–`⌘7`, and 6 scripts have six-number `expect counts` lines; `screenshots.drive` (18 lines) | None |
| **Mockups** | Four frames change content | Four frames replaced by one, and the sidebar redrawn in every main-window frame (about a dozen) | None |
| **Size** | About half a day | About a day | Nothing |

- **A** fixes cause 1 only, with the smallest diff, and makes the labels untrue. It leaves Later and In progress as they are.
- **B** fixes all four causes and Later with one rule. It costs the per-range badges, the direct keys to a range, and the most script churn.
- **C** costs nothing and keeps the complaint.

### 4. Recommendation: B, with one home per task

Sidebar: **Inbox, Today, Upcoming, Done**. Every open task is in exactly one of the first three:

1. In progress: **Today**, in the In progress section, whatever its date. The row shows its date at the right ("Wed 16", or "No date").
2. Otherwise no date: **Inbox**.
3. Otherwise due today or earlier: **Today** (Overdue, then Today), as now.
4. Otherwise: **Upcoming**.

**Upcoming** is one list from tomorrow on, in five sections: **This Week, Next Week, This Month, Next Month, Later**. A section with no tasks is not drawn. Each header carries its range in grey ("14 – 20 Dec", "January"). Each row carries its due text at the right ("Fri", "Mon 14", "Mon 4 Jan"), the same text search results use. There are no day headers inside a section: one level of header, as Things does for the upcoming part of a project.

The rest follows:

- **The user's goal is kept.** "What's this week, next week, this month, next month" is one scroll, in that order, instead of four clicks.
- **Counts** on Inbox, Today and Upcoming add up to the number of open tasks. On the mockup data: 2 + 6 + 9 = 17 (the seed's 16 open tasks plus one Later task, with two more tasks started to show rule 1).
- **Keys:** `⌘1` Inbox, `⌘2` Today, `⌘3` Upcoming, `⌘4` Done. `⌘}` and `⌘{` still cycle.
- **Done** is unchanged: dimmed in place until the day ends, in its one home, and logged in Done.
- **"+ New task"** in Upcoming is due tomorrow.
- **Not added:** collapsing sections, a jump key per section, a count per section, a setting to bring the old rows back.

Rule 1 changes question 6's default: today an In progress task is "also" in its dated place. If the user would rather starting an undated task did not move it out of the Inbox, rule 1 can be limited to dated tasks; it is one condition either way.

Mockups: frames "Proposal (Q19): Upcoming, one list" and "Proposal (Q19): Today, one home per task" on the canvas, in the row titled "Proposal: one home per task".

### 5. Decision for the user

Open question 19 in PLAN.md: **replace the five range views with one Upcoming list, and give every task one home?** Recommended: yes, as section 4. If the answer is no, the cheap fallback is to keep the seven rows and change only causes 2 and 3 of section 1 (overdue in Today only, In progress in Today only): about ten lines, no sidebar change. It stops an undated task reaching a time view and removes one repeat, but the nested ranges, which are most of the noise, stay.

## Sources

Mobbin screens are linked inline. Other sources:

- Todoist keyboard shortcuts: https://todoist.com/help/articles/use-keyboard-shortcuts-in-todoist-Wyovn2
- Todoist Quick Add: https://www.todoist.com/help/articles/use-task-quick-add-in-todoist-va4Lhpzz
- Linear, navigating and the command menu: https://linear.app/enablement/guides/navigating-linear
- Linear changelog, shortcut help: https://linear.app/changelog/2021-03-25-keyboard-shortcuts-help
- Linear changelog, setting status: https://linear.app/changelog/2020-05-26-setting-an-issue-s-status
- Raycast manual, action panel: https://manual.raycast.com/action-panel
- Raycast manual, keyboard shortcuts: https://manual.raycast.com/keyboard-shortcuts
- Raycast, "A fresh look and feel": https://raycast.com/blog/a-fresh-look-and-feel
- Superhuman, "How to build a remarkable command palette": https://blog.superhuman.com/how-to-build-a-remarkable-command-palette/
- Superhuman help, shortcuts and Cmd+K: https://help.superhuman.com/article/478-superhuman-command
- TickTick help, global add and smart date parsing: https://help.ticktick.com/articles/7055782422935240704
- TickTick blog, smart date parsing: https://blog.ticktick.com/?p=73
- The Sweet Setup, TickTick review: https://thesweetsetup.com/?p=106903
- Things for Mac keyboard shortcuts: https://culturedcode.com/things/support/articles/2785159/
- KeyboardShortcuts recorder source: https://github.com/sindresorhus/KeyboardShortcuts/blob/main/Sources/KeyboardShortcuts/RecorderCocoa.swift
- Apple, keyboard navigation and Full Keyboard Access: https://support.apple.com/guide/mac-help/mchlc06d1059
- Apple forums, macOS focus and keyboard navigation: https://developer.apple.com/forums/thread/726209
- Apple forums, Shift-Tab and `onKeyPress`: https://developer.apple.com/forums/thread/825509
- Apple forums, text fields in `List` rows: https://developer.apple.com/forums/thread/766084 and https://developer.apple.com/forums/thread/676515
- Apple forums, `List` scrolling to the focused row: https://developer.apple.com/forums/thread/775976
- Apple forums, `List` selection in Sequoia: https://developer.apple.com/forums/thread/764480
- Apple forums, `.searchable` focus on macOS: https://developer.apple.com/forums/thread/704767
- SwiftUI focus demo for macOS: https://github.com/jbmorley/swiftui-focus-demo
- Apple Human Interface Guidelines (base https://developer.apple.com/design/human-interface-guidelines/), pages: windows, sidebars, split-views, toolbars, the-menu-bar, context-menus, settings, toggles, panels, popovers, sheets, typography, color, dark-mode, materials, sf-symbols, keyboards, undo-and-redo, drag-and-drop, accessibility, app-icons
- Mockup canvas (read only): https://claude.ai/artifact/ECuLKWgboKPGpmjn5Pa36x
- Part 4, Apple HIG, Search fields: https://developer.apple.com/design/human-interface-guidelines/search-fields
- Part 4, Things, searching and Quick Find: https://culturedcode.com/things/support/articles/2803584/ and https://culturedcode.com/things/blog/2019/12/the-quick-find-update/
- Part 4, Linear search: https://linear.app/docs/search
- Part 4, Apple forums, `⌘F` and `.searchable`: https://developer.apple.com/forums/thread/688679; focus returning to the field: https://developer.apple.com/forums/thread/700790
- Part 4, SwiftUI interface in the macOS 27.2 SDK (Xcode 27.2): `searchFocused` (macOS 15), `searchToolbarBehavior` (macOS 26; `.minimize` unavailable on macOS), `ContentUnavailableView.search(text:)` (macOS 14)
- Part 5, Linear docs: creating issues https://linear.app/docs/creating-issues, the editor https://linear.app/docs/editor, assigning issues https://linear.app/docs/assigning-issues, display options https://linear.app/docs/display-options
- Part 5, Linear changelog: new issue creation UI https://linear.app/changelog/2021-03-10-new-issue-creation-ui, issue drafts https://linear.app/changelog/2023-05-11-issue-drafts, editor improvements https://linear.app/changelog/2024-04-24-editor-improvements
- Part 6, Things: the lists https://culturedcode.com/things/support/articles/4001304/, scheduling and deadlines https://culturedcode.com/things/support/articles/2803579/
- Part 6, Todoist: Today view https://www.todoist.com/help/articles/plan-your-day-with-the-todoist-today-view-UVUXaiSs, Upcoming view https://www.todoist.com/help/todoist/get-started/plan-your-week-with-the-upcoming-view-OKOg1mR8
- Part 6, Apple Reminders, view reminder lists on Mac: https://support.apple.com/guide/reminders/remnd854fc47/mac
- Part 6, Linear, My Issues: https://linear.app/docs/my-issues
- Part 6, Akiflow and Sunsama (secondary): https://product.akiflow.com/help/articles/5586271-switching-from-sunsama-to-akiflow, https://fastcompany.com/91178437/akiflow-best-task-todo-app-google-tasks-alternative, https://sunsama.com/compare
