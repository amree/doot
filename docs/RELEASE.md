# Release

Doot is not released. This file tracks what is built, what a person still has to check, and (from M8) the playbook for shipping to the Mac App Store.

## Where things stand (2026-12-10)

| Milestone (PLAN section 13) | Status |
|---|---|
| 0. Project setup | Done. A sandboxed placeholder app launches; `make test` passes. |
| 1. `TodoItem`, Inbox list, add, edit, Done, delete with Undo | Next |
| 2 to 8 | Not started |

## Milestone 0

### Verified

- [x] `make test`: the `StoreLocation` rules pass
- [x] `make build`, and `make xcbuild` (the generated Xcode project, unsigned)
- [x] `make app` produces an ad-hoc signed bundle whose signature carries `app-sandbox` and `network.client` with the hardened runtime flag, and passes `codesign --verify --deep --strict`
- [x] The bundle launches as a Dock app, creates `~/Library/Containers/dev.amree.doot.mac`, and opens its store inside it
- [x] `make run` starts as a foreground app and writes its store to `.build/dev/`, not the container
- [x] KeyboardShortcuts 3.1.0 compiles in Swift 6 mode, and its resource bundle loads in the sandboxed app

### Still needs a human

- [ ] **Reserve the App Store name.** Register `dev.amree.doot.mac` and create the app record in App Store Connect; put the App Apple ID here. Agents do not touch App Store Connect.
- [ ] **Real signing.** Every build so far is ad-hoc or unsigned. A build signed by team `X39HY3TPLT` through the Xcode account has not been made, and `Doot-MAS.entitlements` has not been through a signed archive.
- [ ] **`make install`.** Not run by the agent, since it writes to `/Applications`. `make app` and `open` on the result were run instead.
- [ ] **Placeholder icon.** `Doot.icon` was written by hand and compiles, but has not been opened in Icon Composer or checked in the Dock in the dark, clear and tinted appearances. The real icon is M7.
- [ ] **Liquid Glass look** of the sidebar and toolbar, on screen.
- [ ] **VoiceOver** reads the sidebar item and the empty state.

## Playbook

Arrives in M8, copied from WorkedEnough's `docs/RELEASE.md` (PLAN section 12.1). `make archive` and `make upload` do not exist yet.
