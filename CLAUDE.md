# Doot: agent notes

Personal macOS todo app. Swift 6 and SwiftUI on SwiftPM, SwiftData for storage, local only: no sync, no accounts.

**Read [README.md](README.md) first**: repo map, commands, and the invariants that must not be broken. Then:

- [docs/PLAN.md](docs/PLAN.md): the spec, the milestones (section 13) and what is out of scope
- [docs/RESEARCH.md](docs/RESEARCH.md): the shortcut map (Part 2) and the HIG checklist (Part 3)
- [docs/DECISIONS.md](docs/DECISIONS.md): why things are the way they are; check before changing behaviour, newest entries win

## Working agreements

- Small commits per logical change; update the relevant doc in the same pass.
- New decisions go in `docs/DECISIONS.md` with a date, not buried in PLAN.md.
- **Testable by default.** A new or changed rule goes into `packages/DootCore` as a pure function with its test, before or alongside the wiring. The app layer stays thin: the SwiftData model and store, views, the panel.
- `make test` after core changes, `make xcbuild` after touching `project.yml` or resources, `make open` to see the sandboxed build.
- Dev runs never touch the real store: `make run` sets `DOOT_STORE`. Tests use an in-memory store.
- One dependency, `KeyboardShortcuts`, pinned to the same version in `apps/Doot/Package.swift` and `project.yml`.
- Scope is Mac-only: no server, no web app, no accounts.

## Where things stand

Milestone 0 (project setup) is done: a sandboxed placeholder app with an Inbox sidebar item and an empty state. Milestone 1 (the `TodoItem` model and the Inbox list) is next. Status and the list of things only a person can check live in [docs/RELEASE.md](docs/RELEASE.md).
