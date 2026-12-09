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
- Two-key chords (`G` then `I`). Doot has seven views; `⌘1`–`⌘7` covers them.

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
| Inbox, Today, This Week, Next Week, This Month, Next Month, Done | `⌘1` … `⌘7` | M | View menu, in sidebar order. Focus lands in the list. |
| Next / previous view | `⌘}` / `⌘{` | M | Same keys as tab switching in Safari. The HIG lists them as align right/left for text, which Doot does not have. |
| Move focus list ↔ sidebar | `Tab` / `⇧Tab` | M | Lists are in the default Tab loop. `←` from the list and `→` or Return from the sidebar are aliases. |
| Filter tasks | `⌘F` | M | Focuses the filter field. `↓` or Return moves to the first result; `Esc` clears it and returns to the list. |

**List**

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Move selection | `↑` `↓` (`J` `K`) | L | Section headers are skipped. |
| Extend selection / select all | `⇧↑` `⇧↓` / `⌘A` | L | Every task command applies to the whole selection. |
| First / last task | `⌥↑` / `⌥↓` | L | Standard list keys. |
| New task | `⌘N` | M | File menu. Adds a row in the current view with that view's default date and opens it as a card with the title focused. |
| Open task | Return | L | Opens the row in place as a card (PLAN.md 8.2): title editable, chips for status, date and link. Same as double-click. |
| Toggle Done | Space or `⌘K` | L / M | Done ↔ Todo. `⌘K` is the Task menu item "Mark as Done". |
| Toggle In progress | `P` or `⇧⌘K` | L / M | In progress ↔ Todo. `⇧⌘K` is the Task menu item "Mark as In Progress". |
| Mark as Todo | `⌥⌘K` | M | Task menu. With the two above, every status has a menu command, so the right-click menu is never the only route. |
| Set date… | `⇧⌘D` (`D`) | M | Opens the date popover on the selected row or open card. Decided by the user on 2026-12-10: it replaces Things' `⌘S`, which stays unbound so Save is not redefined. |
| Due today | `⌘T` (`T`) | M | Turn off window tabbing so `⌘T` is not "New Tab". |
| Due tomorrow | `⇧⌘T` | M | |
| Clear date (move to Inbox) | `⇧⌘I` | M | The only way to move a task to Inbox. |
| Reschedule overdue to today | `⇧⌘R` | M | Same as the Reschedule button. Enabled only when something is overdue. |
| Open link | `⌘O` (`O`) | M | Disabled when the task has no link. |
| Copy | `⌘C` | L | Title, and the link on a second line. |
| Delete | `⌫` or `⌘⌫` | L | Edit menu "Delete". No confirmation; undo instead. |
| Undo / Redo | `⌘Z` / `⇧⌘Z` | M | Covers delete, status, date, title, reschedule and create. |

"Move between views" means two things. Navigating is `⌘1`–`⌘7`. Moving a task is changing its date (`⌘T`, `⇧⌘T`, `⇧⌘D`, `⇧⌘I`), because a view is only a date range.

**Task open as a card**

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Edit the title | type | E | The title field has focus on open, cursor at the end. |
| Change status | `⌘K`, `⇧⌘K`, `⌥⌘K` | E | The status chip is a button, so Tab does not reach it by default; the menu commands act on the open task. |
| Change date | `⇧⌘D`, `⌘T`, `⇧⌘T`, `⇧⌘I` | E | `⇧⌘D` opens the popover anchored to the date chip. |
| Open link | `⌘O` | E | |
| Close | `⌘↩` or `Esc` | E | Both close and keep the changes (PLAN.md 8.2). `⌘Z` after closing reverts them. The row stays selected. |
| Close with Return | Return | E | Suggestion, not in PLAN.md: the title is a single line, so plain Return can close too. |
| Delete | `⌘⌫` | E | Plain `⌫` edits the title. |

Bare keys (Space, `P`, `T`, `D`, `O`, `J`, `K`) are off while a card is open, because a text field has focus. Standard text shortcuts (`⌘A`, `⌘Z`, `⌥←`) belong to the field. An empty new task is discarded on close.

**Capture panel**

| Action | Shortcut | Scope | Notes |
|---|---|---|---|
| Save and close | Return | C | Focus returns to the app you were in. |
| Save and add another | `⇧Return` | C | Field clears, panel stays. |
| Paste | `⌘V` | C | Link becomes a chip; text becomes the title. |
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
| `⌘N` | Title field of the new card | After `⌘↩` or `Esc`, the new row is selected. |
| Open a task (Return) | Title field of the card | The row stays selected underneath. |
| Close a card | List | The same row. |
| Mark Done | List | Stays on the same row, because Done tasks stay in place until the end of the day. Space again undoes it. |
| Status or date change that removes the row from this view | List | Next row; if none, previous row. |
| Delete | List | Next row; if none, previous; if the list is now empty, focus stays on the list region and the empty state shows. |
| Undo | List | The restored or changed row. |
| Popover closes | List | The row it was opened from, or its neighbour if it left the view. |
| Filter cleared with `Esc` | List | The row selected before filtering. |
| Settings or shortcuts window closes | Where it was before | Unchanged. |

Rules that keep bare keys safe:

- They run only when the list is the focused region and no card is open.
- They are ignored when any modifier other than Shift is down.
- The sidebar, filter field, popover and panel never act on `P`, `T`, `D`, `O` or Space as task commands.

### 4. Mouse-free audit

"Default" is a path that works with macOS as shipped. "With Keyboard navigation" is what Tab adds once the user turns on System Settings > Keyboard > Keyboard navigation.

| Screen / control | Default path | With Keyboard navigation | Hard in SwiftUI? Workaround |
|---|---|---|---|
| Sidebar | `⌘1`–`⌘7` from anywhere. Or `⇧Tab` from the list, `↑` `↓`, then `→` or Return to enter the list. | Same. | No. Use `List(selection:)`. |
| Task list | Focused on launch. `↑` `↓`, all L keys. | Same. | Bare keys need `onKeyPress` on the list. **Verify** that Space and Return reach it and are not consumed by `List`. |
| "+ New task" row and the New Task toolbar button | `⌘N`. | Tab to the button, Space. | No. The button and the menu item call the same action. |
| Task open as a card | Return on a row opens it with the title focused. Type; `⌘K` `⇧⌘K` `⌥⌘K` for status; `⇧⌘D` or `⌘T` for the date; `⌘O` for the link; `⌘↩` or `Esc` closes. | Tab also moves from the title to the three chips; Space activates one. | **Yes.** Text fields inside `List` rows have a history of focus bugs on macOS. Show the `TextField` only in the open row and set `@FocusState` one run-loop turn after it appears. Fallback: an `NSTextField` in `NSViewRepresentable`. `⌘↩` needs a menu item (File > Close Task) so it works wherever focus is in the card. **Verify in M1.** |
| Status circle | Space, `P`, or `⌘K`, `⇧⌘K`, `⌥⌘K`. | Tab does not reach it unless made focusable; not needed. | No, as long as the circle is not the only way. |
| Status menu (right-click) | Task menu: Mark as Todo, In Progress, Done (`⌥⌘K`, `⇧⌘K`, `⌘K`). | `⌃Return` may open the context menu on the selection. **Verify on 27.** | **Yes.** SwiftUI has no API to open a context menu from a key. Do not rely on it; the Task menu is the keyboard path. |
| Link on a row | `⌘O` or `O`. | Not needed. | No. |
| Due text on a row, date chip in a card (open the popover) | `⇧⌘D` or `D`. | Not needed. | Popover must be anchored to the selected row or the chip, not to the mouse location: keep a "popover item ID" in state and attach `.popover` there. |
| "Reschedule" button | `⇧⌘R`. | Tab, Space. | No. |
| Date popover: text field | Focused on open. Type, Return. | Same. | Set focus with `@FocusState` in `onAppear`; **verify** it takes on first open. |
| Date popover: presets | `↓` from the field, Return. | Same. | Build the presets as a small `List(selection:)` or handle `↓`/`↑`/Return on the field with `onKeyPress`. Plain `Button`s would not be reachable by default. |
| Date popover: calendar | `↓` past the last preset moves focus into it; arrows; Return. | Tab also reaches it. | **Yes.** It is the system graphical `DatePicker`. Whether it takes focus from code and moves by arrow key on 27 is **unverified (check in M2)**. Rule: it ships only if it works from the keyboard. If it does not, remove it; the field and presets already reach every date. Do not build a custom grid. |
| Filter field (toolbar) | `⌘F`; `↓` or Return to results; `Esc` clears. | Same. | `.searchable` plus `.searchFocused` for `⌘F`. Older reports say `.searchable` holds on to focus on macOS; **verify**, and fall back to a plain toolbar `TextField`. |
| Empty state ("New Task" button) | `⌘N`. `⌘1`–`⌘7` still work. | Tab, Space. | **Yes.** An empty `List` may not take focus, so list-level `onKeyPress` will not fire. All commands needed here are menu commands, which do not depend on focus. Keep the `List` in the hierarchy with the empty view as an overlay so focus has somewhere to rest. |
| Capture panel: field | Focused on open. Type, `⌘V`, Return, `⇧Return`, `Esc`. | Same. | **Yes.** It is an AppKit `NSPanel`. Main-menu key equivalents may still fire while it is key, acting on the hidden main window. Override `performKeyEquivalent` on the panel: pass `⌘V` `⌘C` `⌘X` `⌘A` `⌘Z` `⇧⌘Z` to the field and swallow the rest. **Verify in M3.** |
| Capture panel: chips and their x | `⌫` at the start of the field removes the last chip. | Not needed. | Detect "Backspace at position 0" with `onKeyPress(.delete)` and the field's selection; **verify** the selection API on 27, else use an `NSTextField` delegate (`deleteBackward:`). |
| Capture panel: clipboard hint | `⌘V`. | n/a | No. It is a label, not a control. |
| Settings: hotkey recorder | `⌘,`, then Tab to the recorder. Focusing it starts recording; press the new shortcut. `Esc` cancels, `⌫` clears, Tab leaves. | Same. | No. `KeyboardShortcuts.Recorder` is an `NSSearchField`, so Tab reaches it by default. It deliberately skips initial focus so opening Settings does not start a recording (read from the package source). |
| Settings: "Launch at login" and "Fetch link titles" switches | Mirror both as checkable items in the app menu (Doot > Launch at Login, Doot > Fetch Link Titles). Reach them with `⌘?` and typing the name, or `⌃F2` and arrows. | In Settings: Tab to the switch, Space. | **Yes.** Switches are not in the default Tab loop and SwiftUI offers no override. The menu items are the workaround; they bind to the same `@AppStorage` values. |
| Sidebar toggle (toolbar) | `⌃⌘S`. | Tab, Space. | No. Free with `NavigationSplitView`. |
| Shortcuts window | `⌘/` opens, `⌘W` or `Esc` closes. | Same. | No. Read-only. |
| Menu bar | `⌃F2` (system), or `⌘?` and type. | Same. | No. |
| Window | `⌘W` closes, `⌘0` or the Dock reopens, `⌘M` minimises, `⌃⌘F` full screen. | Same. | No. |

Hard spots in one list: the title field of an open card inside a `List`, the popover calendar, opening the context menu by key, the Settings switches, the empty list losing focus, and menu shortcuts leaking into the capture panel.

### 5. Discoverability

- **Menu bar**, in HIG order. Doot: About, Settings…, Launch at Login, Fetch Link Titles, then the standard items. File: New Task, Open Task, Close Task, Open Link, Close Window. Edit: Undo, Redo, Cut, Copy, Paste, Delete, Select All, Find > Filter. View: the seven views, Next View, Previous View, Hide Sidebar, Enter Full Screen. Task: Mark as Done, Mark as In Progress, Mark as Todo, Set Date…, Due Today, Due Tomorrow, Clear Date, Reschedule Overdue. Window: Minimize, Zoom, Bring All to Front, the main window (`⌘0`). Help: Keyboard Shortcuts.
- **Bare keys do not appear in menus.** They appear in the shortcuts window and in tooltips. The context menu shows no shortcuts at all (HIG rule).
- **Shortcuts window (`⌘/`).** A small separate window, not a modal sheet, so it can stay open while you try the keys. Four groups (Capture, Move around, Change a task, Dates), built from the same command table as the menus so it cannot go out of date. It shows the capture hotkey as currently set.
- **Tooltips** via `.help("Mark as done (Space)")` on the status circle, `+`, Reschedule, link and due text.
- **Empty states** name one shortcut each: Inbox shows the capture hotkey, time views show `⌘N`.
- **Capture panel footer** shows the keys that apply to the current state.
- No tour, no first-run sheet.

### 6. Accessibility

**VoiceOver**

- A row is one element: "Send November invoice, to do, due today". Add "has link" when it has one. Overdue reads "2 days late".
- The status circle is not a separate stop. Its actions are custom actions on the row (`accessibilityAction(named:)`): Mark as done, Mark in progress, Set deadline, Open link, Delete.
- Section headers get the header trait so the rotor can jump between days.
- Sidebar rows read label and count: "Today, 4 tasks".
- Chips read "Deadline, Friday 11 December, remove button".
- When a date phrase is recognised, post an announcement ("Deadline set to Friday 11 December"), because the words disappearing from the field is silent otherwise.

**Full Keyboard Access and Keyboard navigation**

- Do not hide focus rings (`focusEffectDisabled`) on anything interactive.
- Custom controls (status circle, chips) need a visible focus state of their own.
- Test once with Keyboard navigation on and once with Full Keyboard Access on: Tab order should be sidebar, filter, list.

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

- One `@FocusState` enum for the window: `.sidebar`, `.filter`, `.list`, `.cardTitle(id)`.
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
- Close on `resignKey` and discard the draft, as `Esc` does.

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

- PLAN.md section 8.5 now matches this: `NavigationSplitView`, a unified toolbar with the view name as title and the date as subtitle, and one trailing group with Filter and New Task. The mockups draw it that way.
- Both toolbar items need menu commands: File > New Task `⌘N` and Edit > Find > Filter `⌘F`.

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
| Edit | Undo, Redo · Cut, Copy, Paste, Delete, Select All · Find > Filter `⌘F` |
| View | Inbox … Done `⌘1`–`⌘7` · Next View `⌘}`, Previous View `⌘{` · Hide Sidebar `⌃⌘S` · Enter Full Screen `⌃⌘F` |
| Task | Mark as Done `⌘K`, Mark as In Progress `⇧⌘K`, Mark as Todo `⌥⌘K` · Set Date… `⇧⌘D`, Due Today `⌘T`, Due Tomorrow `⇧⌘T`, Clear Date `⇧⌘I` · Reschedule Overdue `⇧⌘R` |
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
- **No sheets and no alerts in v1.** Delete relies on Undo.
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
| `⌘T` Due Today | Show Fonts | Redefined. Doot has no fonts; Things uses it the same way. |
| `⌘{` `⌘}` Previous/Next View | Align left/right | Redefined. No text alignment in Doot; Safari uses them for tabs. |
| `⌥⌘C` Copy Link (scope add) | Copy Style | Redefined. No text styles in Doot. |
| `⌘K`, `⇧⌘K`, `⌥⌘K`, `⇧⌘T`, `⇧⌘I`, `⇧⌘R`, `⌘1`–`⌘7`, `⌘0`, `⌘/`, `⌘↩`, `⌘⌫`, `⌥⌘←`, `⌥⌘→` | Not in the table | Free. Shift marks the related command and Option the less common one, as the HIG asks. |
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
