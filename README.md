# Doot

A minimal macOS todo app: press a hotkey in any app, type or paste a task, and it lands in a list sorted by when it is due. Local only. No accounts, no server, no sync.

**Status: milestone 0.** The app launches, sandboxed, with an Inbox sidebar item and an empty state. It cannot hold a task yet. The plan for the rest is [docs/PLAN.md](docs/PLAN.md), section 13.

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
                            the capture hotkey's name
    MainView.swift          sidebar and detail; one Inbox item and its empty state for now
    Store.swift             the SwiftData container and the DOOT_STORE override
    Resources/              Info.plist, entitlements (ad-hoc and Mac App Store),
                            Assets.xcassets (accent colour), Doot.icon (placeholder icon)

packages/DootCore/          pure logic and its tests; no SwiftUI, no SwiftData
  Sources/DootCore/
    StoreLocation.swift     what a DOOT_STORE value means
  Tests/                    Swift Testing, one test per stated rule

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
make clean
```

`make snapshots` is a stub until milestone 1 gives it a screen to render.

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
- **`DOOT_STORE` is compiled out of release builds.** Nothing outside the sandbox container may redirect a shipped build's data.
- **The store path is always explicit.** Never SwiftData's `default.store`, which an unsandboxed debug build would share with other apps.
- **`DootCore` imports Foundation only.** The `@Model` class and the container stay in the app.
