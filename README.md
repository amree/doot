# Doot

A minimal macOS todo app: press a hotkey in any app, type or paste a task, and it lands in a list sorted by when it is due. Local only. No accounts, no server, no sync.

**Status: milestone 1.** A plain todo list: the Inbox shows undated tasks; you can add one inline, edit its title, toggle Done and delete with Undo, all from the keyboard. Dates, the other views and the capture hotkey come next. The plan for the rest is [docs/PLAN.md](docs/PLAN.md), section 13.

## Start here

| Doc | Read it when |
|---|---|
| [docs/PLAN.md](docs/PLAN.md) | You need the spec: data model, views, capture, date parsing, links, milestones, what is out of scope. |
| [docs/RESEARCH.md](docs/RESEARCH.md) | You need the full shortcut map or the Human Interface Guidelines checklist. |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Before changing behaviour or reopening a design choice. Newest first; later entries win. |
| [docs/RELEASE.md](docs/RELEASE.md) | You want to know what is done and what a person still has to check. |

## Repo map

```
apps/Doot/                  the app (SwiftPM executable)
  Package.swift             depends on DootCore and KeyboardShortcuts 3.1.0; Swift 6 mode,
                            main-actor default isolation, macOS 27
  Sources/Doot/
    App.swift               @main scene, AppDelegate (closing the window does not quit),
                            the menu bar commands, the capture hotkey's name
    TodoItem.swift          the one @Model, with every field PLAN 3.1 lists
    ListModel.swift         selection, the open row, every task command and its undo
    MainView.swift          sidebar, the Inbox list, rows, status glyphs, empty state
    Store.swift             the SwiftData container and the DOOT_STORE override
    Debug/                  debug builds only: Snapshots (make snapshots), Drive (make drive)
    Resources/              Info.plist, entitlements (ad-hoc and Mac App Store),
                            Assets.xcassets (accent colour), Doot.icon (placeholder icon)

packages/DootCore/          pure logic and its tests; no SwiftUI, no SwiftData
  Sources/DootCore/
    StoreLocation.swift     what a DOOT_STORE value means
    Status.swift            Todo, In progress, Done; what "toggle Done" sets
    ListRules.swift         what a list shows, its order, where selection goes
    DriveScript.swift       the drive-mode script format and its parser
  Tests/                    Swift Testing, one test per stated rule

scripts/screenshots.drive   make drive: the main flows, light and dark, with screenshots
scripts/check/              make check: drive scripts with expect steps, one per fixed bug;
                            relaunch/ runs in order on one store, quitting between parts

Makefile                    build, test, run, app, open, install, xcodeproj, xcbuild, clean
project.yml                 XcodeGen spec for the store build; Doot.xcodeproj is git-ignored
ExportOptions.plist         App Store export settings, used from M8
design/icon.svg             the icon master
docs/                       PLAN, RESEARCH, DECISIONS, RELEASE
```

## Commands

```sh
make test      # core tests
make build     # debug build of the app
make run       # debug build, unbundled and unsandboxed, on a throwaway store; Ctrl-C quits
make app       # sandboxed, ad-hoc signed apps/Doot/.build/Doot.app
make open      # make app, then launch it
make install   # make app, copy to /Applications, relaunch
make xcbuild   # regenerate Doot.xcodeproj and build it unsigned: checks project.yml
make check     # make test, then every scripts/check drive script; fails on any mismatch
make snapshots # render each screen, light and dark, to .build/snapshots/
make drive     # run scripts/screenshots.drive inside the app; prints state, saves screenshots
make clean
```

## Test tools

Both are compiled into debug builds only (`#if DEBUG`) and never open the real store: snapshots are always in memory, and drive is in memory unless `DOOT_STORE` names a file (to check that tasks survive a relaunch).

### `make snapshots`

`Doot --snapshots <dir>` renders each screen offscreen, in light and dark, to PNGs, from the canvas's sample tasks with "today" pinned to Thursday 10 December 2026. `SNAP_DIR=...` changes the folder. Use it as the before and after record for any UI change. Add a screen by adding a line to the `shots` list in `Debug/Snapshots.swift`.

Offscreen the window is never key, so selection draws grey, the glass sidebar comes out blank, and an open title field looks like plain text. Drive screenshots cover those.

### `make drive`

`Doot --drive <script>` runs a script of key presses inside the app and prints the state after each step: whether the app and window are active, the first responder, the undo and redo titles, and every row (`>` selected, `[x]` done, `✎` being edited). It then quits. A watchdog kills it if a step hangs.

The keys are real `NSEvent`s posted to the app's own event queue, so they take the same route as a person's: menu key equivalents first, then the focused list or text field, and the undo group closes after each one. Nothing leaves the process, so no Accessibility or Input Monitoring permission is needed. Screenshots use `screencapture -l` on the window, which needs Screen Recording for the terminal.

```
# comment
seed               insert the sample tasks
key cmd+n          one key press; modifiers cmd, shift, opt, ctrl; named keys
                   return, esc, space, delete, tab, up, down, left, right
type Buy milk      types the rest of the line, one key press per character
wait 0.5           seconds
seed 30            insert 30 numbered tasks, for long-list cases
shot path.png      screenshot of the main window
menu               print every menu item with its shortcut and enabled state
appearance light   force the app's appearance (light, dark, system); the system's is untouched
expect count 3                    rows in the list
expect selected "Call the bank"   the only selected row (or: none)
expect done "X" / expect todo "X" a row with this title and status
expect missing "X"                no row has this title
expect editing "draft"            the open row's draft (or: none)
expect undo "Undo Delete Task"    the undo title (or: none)
expect focus text / list          what has keyboard focus
```

A failed `expect` prints `EXPECT FAILED` with what it found and exits 1, so `make check` stops. Every bug fixed in the app gets a script in `scripts/check/` that fails before the fix and passes after.

`SCRIPT=path` runs another script. The `swift build` binary has no asset catalog, so selection draws in the system blue; for the real indigo accent, run `make xcbuild` first and then `make drive DRIVE_BIN=.build/xcode/Build/Products/Debug/Doot.app/Contents/MacOS/Doot`.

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
- **`DOOT_STORE`, `--snapshots` and `--drive` are compiled out of release builds.** Nothing outside the sandbox container may redirect a shipped build's data. `make app` then `strings` on the binary should find none of the three.
- **Every command is a menu item, and the list and menus call the same `ListModel` methods.** Bare keys (Space, ⌫, Return, J, K) are handled on the list only and never become menu key equivalents, so a text field always gets its letters.
- **Undo is registered by `ListModel`, not SwiftData.** Each change registers its own inverse with a name; do not also turn on `isUndoEnabled`.
- **The store path is always explicit.** Never SwiftData's `default.store`, which an unsandboxed debug build would share with other apps.
- **`DootCore` imports Foundation only.** The `@Model` class and the container stay in the app.
