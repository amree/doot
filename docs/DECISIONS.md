# Decisions

Historical record. Current spec is [PLAN.md](PLAN.md).

Newest first. Anything above overrides older entries that contradict it.

## 2026-12-10

- **`make app` assembles the bundle by hand; the xcodebuild fallback is not needed.** PLAN 13.1 asked for this to be checked in M0. The hand-assembled, ad-hoc signed, sandboxed `Doot.app` was built and launched, and each of the three risks was tested. (1) Asset catalog and icon: one `actool` call compiles `Assets.xcassets` and `Doot.icon` into `Assets.car` and `Doot.icns` and writes the Info.plist keys (`NSAccentColorName`, `CFBundleIconName`, `CFBundleIconFile`), which `PlistBuddy Merge` adds; the sidebar draws in the indigo accent. (2) `KeyboardShortcuts` resource bundle: SwiftPM's generated accessor looks in `Contents/Resources` first and has no build-path fallback, so `make app` copies `*.bundle` there; a throwaway `KeyboardShortcuts.Recorder` in the sandboxed app drew its localised "Record Shortcut" label, and `codesign --verify --deep --strict` passes. (3) SwiftData macros: a throwaway `@Model` class compiled under `swift build -c release`. The resulting bundle has the same contents as the Xcode build of `project.yml`. Cost: a new resource must be added in two places (README, Invariants), and `make xcbuild` is the check.
- **KeyboardShortcuts 3.1.0, pinned exactly.** The version the plan names resolves and compiles in Swift 6 mode with main-actor default isolation, under both `swift build` and Xcode. The earlier spike had only tried 2.4.0. M0 declares the hotkey's name and registers nothing.
- **Main-actor default isolation is set in both builds**: `.defaultIsolation(MainActor.self)` in `apps/Doot/Package.swift` and `SWIFT_DEFAULT_ACTOR_ISOLATION: MainActor` in `project.yml`. `DootCore` keeps the language default (nonisolated), since it is pure logic.
- **The store sits at `Application Support/Doot/Doot.store`, and M0 already opens it.** The container has an empty schema until M1 adds `TodoItem`; opening it now makes the `DOOT_STORE` override real and testable. The URL is explicit so an unsandboxed debug build never writes SwiftData's shared `default.store`. `make run` sets `DOOT_STORE` to `.build/dev/Doot.store`.
- **What a `DOOT_STORE` value means is a `DootCore` rule** (`StoreLocation`): unset or blank is the standard store, `memory` is in-memory, anything else is a file path. The app reads the variable under `#if DEBUG` only.
- **`make run` sets the activation policy to regular.** The unbundled binary has a bundle ID through the embedded Info.plist, but LaunchServices starts it as a background process with no Dock icon. One line in the app delegate fixes it and does nothing in the real bundle.
- **Placeholder icon: a hand-written `Doot.icon`.** `icon.json` plus the two bead layers cut from `design/icon.svg`. `actool` accepts it and renders the two beads on a pale tile. It has not been opened in Icon Composer; the real icon is M7.
- **`make archive` and `make upload` are left out until M8.** They need the Xcode account and the App Store Connect key, and nothing before M8 uses them. `ExportOptions.plist` is in place. `make xcbuild` is added: an unsigned Debug build of the generated project.
- **`make snapshots` is a stub that prints a message.** The offscreen renderer arrives with the first screen that has content (M1).
