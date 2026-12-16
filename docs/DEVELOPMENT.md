# Developing Doot

Everything technical that used to live in the README: the repo map, every `make` target, the test tools, where data goes, and the invariants that must not be broken. Agent rules and working agreements are in [CLAUDE.md](../CLAUDE.md); the spec is [PLAN.md](PLAN.md).

## Repo map

```
apps/Doot/                  the app (SwiftPM executable)
  Package.swift             depends on DootCore and KeyboardShortcuts 3.1.0; Swift 6 mode,
                            main-actor default isolation, macOS 27
  Sources/Doot/
    App.swift               @main scene, AppDelegate (closing the window does not quit,
                            builds the capture panel, registers the hotkey), the menu bar commands
    Capture.swift           the capture panel: NSPanel, its SwiftUI content, the pills
                            (what it says is CaptureDraft's, the keys CaptureKeys')
    DraftViews.swift        the title field (a paste is the paste action: its own field
                            editor), the note (DraftNote), the status,
                            date and link pills (DraftPills), clipboard hint, "Added: …" and key hints, shared
                            by the capture panel and the ⌘N card (one implementation)
    Links.swift             starting a link title fetch, opening a link (both with drive seams)
    Settings.swift          the hotkey's name and default, Settings, Appearance, Launch at
                            Login, the Doot menu's switches and View > Appearance
    TaskAgeText.swift       a row's age in Anytime and All (TaskAge's text)
    DockIcon.swift          the Dock icon's badge (DockBadge's count), and when it is redrawn
    DueAlerts.swift         the daily notification about tasks due today: when it is checked, the
                            permission, the click (off in drive, snapshots and make run)
    Shortcuts.swift         Help > Keyboard Shortcuts (⌘/): ShortcutMap, drawn
    TodoItem.swift          the one @Model, with every field PLAN 3.1 lists
    ListModel.swift         ListState adapted to SwiftData and the window's UndoManager; the
                            day-change observers
    MainView.swift          sidebar, section headers, rows, the open card, empty states, the
                            toolbar search field (NSSearchField: ↓, Return and Esc; a button
                            in a narrow window, SearchToolbar)
    DatePopover.swift       the date popover: field, presets, calendar (DatePopoverState decides)
    Store.swift             the SwiftData container and the DOOT_STORE override
    Debug/                  debug builds only: Snapshots (make snapshots), Drive (make drive)
    Resources/              Info.plist, entitlements (ad-hoc and Mac App Store),
                            Assets.xcassets (accent colour), Doot.icon (placeholder icon)
  Tests/DootTests/          the app's own mapping: every TodoItem field is in TaskRecord and
                            survives the round trip (undo snapshots records)

packages/DootCore/          pure logic and its tests; no SwiftUI, no SwiftData
  Sources/DootCore/
    StoreLocation.swift     what a DOOT_STORE value means
    Status.swift            Todo, In progress, Done; what the toggles set
    Capture.swift           what a capture saves as its title
    DateParser.swift        "tomorrow", "next fri", "dec 24": the pre-pass plus the system's
                            date detectors (through NSSpellChecker, which takes a reference date)
    ListRules.swift         Done visibility, order, where selection goes, the link chip label
    RecentlyDeleted.swift   the 30 days, days left, what is purged, the confirmations' text
    Search.swift            search: words, matching (title, link, note), highlight ranges, the
                            results' sections, the count text
    Appearance.swift        System, Light, Dark, and what a stored value means
    ShortcutMap.swift       the shortcuts window's map
    LinkRules.swift         links in pasted text, host labels and titles, page titles, the
                            login-page check, which title wins
    LinkFetch.swift         the title fetch: the gate, the URLSession fetcher (HTML only,
                            ephemeral, 5 s, 512 KB, up to </head>, web redirects only)
    TaskAge.swift           a task's age on its row ("3w"), and where it shows
    DockBadge.swift         the Dock badge: Today's sidebar count, and its label
    DueAlert.swift          the daily alert: whether it is due, and its text
    ManualOrder.swift       manual order: keys between neighbours, at the ends, renumbering
    DropRules.swift         where a dragged row lands: the sidebar row, above or below a row
    ShortcutCommands.swift  the commands' keys from ShortcutMap (context menus, tooltips)
    Views.swift             the views: one home per task (Inbox, Today, Upcoming, Anytime),
                            Upcoming's ranges, All, sections, counts, new-task dates
    DateRules.swift         presets, due text ("2d late"), day headers, whole-day counts
    CalendarDay.swift       a due date as a calendar day (yyyymmdd), the same in any time zone
    ListState.swift         the main window: view, selection, the open card, the popover, every
                            task command; each returns its store writes and its undo step
    Tasks.swift             TaskRecord, StoreChange, UndoStep, ListEffect: what ListState
                            reads and returns
    Drafts.swift            CaptureDraft (a new task's text, status, date and link pills, the link's
                            title and fetch, hints, save and add another; the panel and ⌘N)
                            and TitleDraft (an existing task's title)
    DatePopoverState.swift  the popover's field, presets and arrows
    Keys.swift              the list's bare keys (ListKeys), the panel's Command keys (CaptureKeys)
    MenuState.swift         what enables each menu item
    DriveScript.swift       the drive-mode script format and its parser
  Tests/                    Swift Testing, one test per stated rule

scripts/screenshots.drive   make drive: the main flows, light and dark, with screenshots
scripts/toolbar-screenshots.drive   the toolbar at the minimum width, ~900 and wide, light and dark
scripts/capture-screenshots.drive   Settings and the capture panel over Finder, light and dark
scripts/check/              make check: drive scripts with expect steps, only for what needs
                            a real window (focus, key routing, the panel, menus, the
                            adapter's undo); relaunch/ runs in order on one store, quitting
                            between parts
scripts/preflight.sh        make preflight: release checks on a built .app (also run by make archive)

Makefile                    build, test, run, app, preflight, open, install, xcodeproj, xcbuild,
                            archive, upload, clean
project.yml                 XcodeGen spec for the store build; Doot.xcodeproj is git-ignored
ExportOptions.plist         App Store export settings (make archive)
CHANGELOG.md                what each version adds
design/icon.svg             the icon master
docs/                       PLAN, RESEARCH, DECISIONS, RELEASE, DEVELOPMENT (this file), ICON
```

## Commands

```sh
make test      # core tests, then the app's mapping tests
make build     # debug build of the app
make run       # debug build, unbundled and unsandboxed, on a throwaway store; Ctrl-C quits
make app       # sandboxed, ad-hoc signed apps/Doot/.build/Doot.app
make preflight # release checks on a built .app (APP=path; --store checks via make archive)
make open      # make app, then launch it
make install   # make app, copy to /Applications, relaunch
make xcodeproj # regenerate Doot.xcodeproj from project.yml (needs XcodeGen)
make xcbuild   # regenerate Doot.xcodeproj and build it unsigned: checks project.yml
make check     # make test, then every scripts/check drive script; fails on any mismatch
make snapshots # render each screen, light and dark, to .build/snapshots/
make drive     # run scripts/screenshots.drive inside the app; prints state, saves screenshots
make store-shots # render docs/appstore/shots.html to the 2880x1800 App Store screenshots
make site      # deploy web/ to doot.amree.dev (a person runs it; agents never do)
make archive   # team-signed Release archive, export the .pkg to .build/export, preflight --store on its app (a person runs it)
make upload    # make archive, then send the .pkg to App Store Connect; reads the API key with op (a person runs it)
make clean
```

**Agents:** never run `make site`, `make archive` or `make upload`. Build the bundle with
`make app APP=<scratch>/Doot.app` (then `make preflight APP=<same>`), never plain `make app`,
`make open` or `make install`: they replace `apps/Doot/.build/Doot.app` or `/Applications/Doot.app`,
which the user may be running. (Also in [CLAUDE.md](../CLAUDE.md).)

## Test tools

Both are compiled into debug builds only (`#if DEBUG`) and never open the real store: snapshots are always in memory, and drive is in memory unless `DOOT_STORE` names a file (to check that tasks survive a relaunch).

### `make snapshots`

`Doot --snapshots <dir>` renders each screen offscreen, in light and dark, to PNGs, from the canvas's sample tasks with "today" pinned to Thursday 10 December 2026 and weeks starting on Monday: the four views, Today with two more tasks started (the canvas "Proposal (Q19)" frame), the empty Today and a task open as a card. `SNAP_DIR=...` changes the folder. Use it as the before and after record for any UI change. Add a screen by adding a line to the `shots` list in `Debug/Snapshots.swift`.

Offscreen the window is never key, so selection draws grey, the glass sidebar comes out blank, and an open title field looks like plain text. Drive screenshots cover those.

### `make drive`

`Doot --drive <script>` runs a script of key presses inside the app and prints the state after each step: whether the app and window are active, the first responder, the undo and redo titles, the view, the sidebar counts, whether the date popover is open, and every section header and row (`>` selected, `[x]` done, `[~]` in progress, `✎` open as a card, the due date). It then quits. A watchdog kills it if a step hangs. Every script starts with the main window at 900 x 600 (a saved frame never changes what it sees); `size` changes it. The clock is pinned to Thursday 10 December 2026 (it still ticks) and weeks start on Monday, so scripts do not depend on the day they run.

The keys are real `NSEvent`s posted to the app's own event queue, so they take the same route as a person's: menu key equivalents first, then the focused list or text field (or a popover's window while it is open), and the undo group closes after each one. Command shortcuts with Shift or Option are built from the key code through `CGEvent`, so their characters come from the keyboard layout as in a real press; without that, `⇧⌘K` and `⇧⌘Z` never matched their menu items. Nothing leaves the process, so no Accessibility or Input Monitoring permission is needed. Screenshots use `screencapture -l` on the window, or the window's screen area while a popover is open; both need Screen Recording for the terminal.

```
# comment
seed               insert the sample tasks
key cmd+n          one key press; modifiers cmd, shift, opt, ctrl; named keys
                   return, esc, space, delete, tab, up, down, left, right
type Buy milk      types the rest of the line, one key press per character
wait 0.5           seconds
seed 30            insert 30 numbered tasks, for long-list cases
seed demo          the store screenshots' neutral demo tasks (scripts/store-shots.drive)
shot path.png      screenshot of the main window
size 720 500       resize the main window's content (top left kept), for narrow-width checks
alert confirm      press the confirmation alert's delete button (alert cancel: Cancel);
                   `key return` and `key esc` reach the alert as keys
menu               print every menu item with its shortcut and enabled state
appearance light   force the app's appearance (light, dark, system); the system's is untouched
now 2026-12-11     move the clock to 9:00 that day and post the day-change notification
expect count 3                    rows in the current view
expect view "Upcoming"            the view shown ("Search" while searching)
expect sections "In progress | Overdue | Today"   the section headers, top to bottom
expect counts 3 4 10              sidebar counts: Inbox, Today, Upcoming
expect due "X" 2026-12-11         a task's due date (or: none); any view
expect inprogress "X"             a row with this status (also done, todo)
expect popover open / closed      any popover (date, link or status)
expect selected "Call the bank"   the only selected row (or: none)
expect done "X" / expect todo "X" a row with this title and status
expect missing "X"                no row has this title
expect editing "draft"            the open row's draft (or: none)
expect undo "Undo Delete Task"    the undo title (or: none)
expect focus text / list / sidebar / popover / panel / recorder / search / note   what has keyboard focus
hotkey             call what the capture hotkey calls (toggle the panel)
activate com.apple.finder   bring another app forward (put back when the script ends)
menuitem Fetch Link Titles  choose a main-menu item by its title
settings reset     capture shortcut, Fetch Link Titles, Launch at Login, Appearance to their defaults
shot panel p.png   the screen around the capture panel, so the app behind it shows
shot window p.png  the key window (Settings)
expect panel open / closed        the capture panel
expect capture "Buy milk"         the panel's text (or: none when closed)
expect chip "Fri 11 Dec"          the panel's date chip (or: none)
expect hints "↓ Note | Esc Close" the panel's footer hints, joined by " | "
expect active yes / no            whether Doot is the frontmost app (owns the menu bar)
expect shortcut "⌥Space"          the stored capture hotkey (or: none)
expect setting fetch on / login off   the Settings switches
expect appearance dark            Settings > Appearance as stored and as applied
expect note "Ask for Dev"         the panel's or the open card's note (or: none)
expect window "Doot Settings"     the key window's title
expect mainwindow shown / hidden  the main window is on screen (and Doot not hidden)
expect hotkey registered          the hotkey's handler is registered and its shortcut held
unhide             unhide Doot, as a Dock click does
paste https://… | Page title   paste into the focused field (one insertion, as ⌘V); the
                   optional title is what the clipboard would carry; no pasteboard
clipboard link     fake the panel's "link on clipboard" check (or: none)
expect link "linear.app/…/ENG-482"  the draft's link chip (or: none)
expect added "Pay rent"           the draft's "Added: …" line (or: none)
expect fetches 1                  link fetches started since launch
expect requests 2                 HTTP requests the drive stub served (a redirect is two)
expect searchfield shown / button the toolbar's search item: the field, or the collapsed button
expect width 660                  the main window's content width
expect alert "Delete “X” immediately?"   the confirmation alert's message (or: none)
expect deleted 2                  tasks in Recently Deleted
expect opened "https://…"         the last link Open Link would have opened (or: none)
```

**Drive never reaches the network, the pasteboard or a browser.** At start, the link fetcher's `URLSession` gets `DriveStub` as its protocol class: every request is answered in the process after a second (`/redirect` is a 302 to a login page) and counted. Open Link only records the URL, and the clipboard check is faked.

**The global hotkey cannot be pressed by drive.** Posting the key event to Doot's own pid (`CGEvent.postToPid`) is not delivered without Accessibility, so `hotkey` runs the closure `CaptureController.registerHotkey()` handed to KeyboardShortcuts (and fails if it was never registered); `expect hotkey registered` checks that this process holds the shortcut as a Carbon hotkey. A real press from another app is on the human list. `CapturePanel` is non-activating: with it key, `NSApp.isActive` reads true while the other app stays frontmost, so `expect active` reads the frontmost app.

**Settings scripts touch real defaults.** The capture shortcut and Fetch Link Titles are stored in the debug build's `UserDefaults` (`dev.amree.doot.mac`, the unsandboxed domain; the sandboxed app has its own), so scripts that change them start and end with `settings reset`, and `make check` leaves a `make run` shortcut at the default. Launch at Login is simulated in drive mode and never registers a login item.

Drive fails if Doot quits before the script's last step (only the relaunch scripts end on `⌘Q`).

A failed `expect` prints `EXPECT FAILED` with what it found and exits 1, so `make check` stops. Every bug fixed gets a test that fails before the fix and passes after: a unit test in DootCore wherever the behaviour lives there, a script in `scripts/check/` only for what needs the window (focus, key routing, the panel, menus).

`SCRIPT=path` runs another script. The Makefile passes `-ApplePersistenceIgnoreState YES` so a run never restores the last run's windows (the Xcode bundle otherwise relaunched with no main window after a script closed it); add it when running the binary by hand. The `swift build` binary has no asset catalog, so selection draws in the system blue; for the real indigo accent, run `make xcbuild` first and then `make drive DRIVE_BIN=.build/xcode/Build/Products/Debug/Doot.app/Contents/MacOS/Doot`.

Needs Xcode 27 and, for `make xcodeproj` and `make xcbuild`, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

### Where the data goes

| Build | Store |
|---|---|
| `make app`, `make install`, the store build | `~/Library/Containers/dev.amree.doot.mac/Data/Library/Application Support/Doot/Doot.store` |
| `make run` | `.build/dev/Doot.store` in the repo, through `DOOT_STORE` |

`DOOT_STORE` is a file path, or `memory` for a store that is never written to disk. Only debug builds read it. Override the `make run` location with `make run DEV_STORE=/some/path`.

## Invariants

- **Two build paths, one set of inputs.** `make app` assembles the bundle by hand from `swift build` output; the store build goes through `project.yml` and Xcode. Both read the same `Info.plist`, asset catalog, `Doot.icon` and sources. A new resource has to be added to both: the `app` target in the Makefile and, if it is not under `Sources/Doot`, `project.yml`. Run `make xcbuild` after either changes.
- **SwiftPM resource bundles go in `Contents/Resources`.** `KeyboardShortcuts` loads its strings from `KeyboardShortcuts_KeyboardShortcuts.bundle` there and crashes on first use if the bundle is missing. `make app` copies every `*.bundle` from the build output.
- **The dependency pin and the default isolation are stated twice**, in `apps/Doot/Package.swift` and in `project.yml`. Change both.
- **`DOOT_STORE`, `--snapshots` and `--drive` are compiled out of release builds.** Nothing outside the sandbox container may redirect a shipped build's data. `make preflight` checks it, but optimised Swift keeps strings of 15 bytes or less inline, so the three names alone prove nothing in a release binary; it also looks for two long literals from `Debug/` (see `scripts/preflight.sh`).
- **Behaviour lives in DootCore, with unit tests** (user rule, 2026-12-10). The app adapts it: `ListModel` writes `ListState`'s effects to SwiftData and registers its undo steps; the views keep focus, scrolling and the panel. A drive script is for what only a real window shows.
- **Every command is a menu item, and the list and menus call the same `ListModel` methods.** Bare keys (Space, ⌫, Return, J, K, T, D, ⇧D, O, S, C, /, ?, #, G sequences; `ListKeys`) are handled on the list only and never become menu key equivalents, so a text field always gets its letters. Context menus show the main menu's chord for each item (`ShortcutMap.menuKey`), never a bare key.
- **Undo is `ListState`'s, registered by `ListModel`, not SwiftData.** Each command returns one named `UndoStep`; `perform` returns its inverse. Do not also turn on `isUndoEnabled`.
- **The store path is always explicit.** Never SwiftData's `default.store`, which an unsandboxed debug build would share with other apps.
- **No main-window command fires while the capture panel is key.** `CapturePanel.performKeyEquivalent` does what `CaptureKeys.action` says: the text keys go to the field, every other Command key is swallowed. A new menu shortcut needs nothing; a new text shortcut for the field goes in `CaptureKeys`.
- **The capture panel is built once and never activates Doot.** Keep `.nonactivatingPanel` in its init style mask and `hidesOnDeactivate = false`.
- **`DootCore` imports Foundation only**, except `DateParser.swift`, which needs AppKit's `NSSpellChecker` for a date detector that takes a reference date (DECISIONS, M4). The `@Model` class and the container stay in the app.

## The app in detail (the v1 status, kept from the old README)

The full main window (since 1.1, DECISIONS 2026-12-14): Inbox, Today, Upcoming, Anytime, Done, All and Recently Deleted in the sidebar with counts (`⌘1`–`⌘7`), every open task in exactly one of Inbox, Today, Upcoming and Anytime and all of them in All; the Inbox holds tasks not yet sorted, `⇧⌘M` (or a drag onto the sidebar) moves them to Anytime and back, and a date sorts a task. Recently Deleted: a deleted task waits there with every field for 30 days ("29 days" on its row), then is purged; `⌘⌫` there recovers it to its home view, `⌫` or `⌥⌘⌫` deletes it for good and `⇧⌘⌫` empties the view, each after a confirmation; Upcoming is one list from tomorrow, in sections This Week, Next Week, This Month, Next Month and Later; three statuses (Todo, In progress, Done); due dates set from the keyboard (`⌘T`, `⇧⌘T`, `⇧⌘I`, `⇧⌘R`) or the date popover (`⇧⌘D`); Overdue and In progress sections in Today; Return opens a task as a card. From any app, `⌥Space` opens the capture panel: type a task, Return saves it to the Inbox, `⇧Return` saves and stays open, Esc discards. Type a date in the panel ("fri", "next fri", "in 3 days", "dec 24", "fri 3pm") and a date chip shows it; the task is saved due that day, without the date words. `⌘←` then `⌫` removes the chip and keeps the words. The date popover's field reads the same phrases. Paste a link into the panel or a `⌘N` card and it becomes a link chip, with a title from the clipboard, the link's host at once, then the page's own title fetched over the network (HTML only, no cookies; off with Fetch Link Titles); a mixed paste puts the rest in the title. `⌘O` (or `O`, or a click on the host) opens a task's link. `⌘↩` saves in the panel too, `⇧Return` keeps the date chip for the next task and says what was added, and a panel that loses focus keeps its text for the next open (Esc discards). Settings (`⌘,`) has Appearance (System, Light, Dark; also View > Appearance), the shortcut recorder, Launch at Login, Fetch Link Titles and Show Count on Dock Icon. `⌘F` searches every task (title, link and note; every word, case and accents ignored): results replace the list, live tasks by due date then Done, `↓` or Return goes into them, Return opens a result as a card, Esc goes back to the view and row; in a narrow window the search field is a magnifying-glass button until `⌘F` or a click. Every task can have a plain-text note: Tab or `↓` from the title in a card or the panel (the footer says "↓ Note"; `⇧Tab`, or `↑` on its first line, goes back), Return is a new line there, `⌘↩` saves, `⇧⌘↩` saves and adds another; rows with a note show a small glyph. Help > Keyboard Shortcuts (`⌘/`) lists the whole map; Window > Main Window (`⌘0`) brings the window back. M7 (the real icon) comes next. The plan for the rest is [docs/PLAN.md](PLAN.md), section 13.
