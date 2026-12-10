# Doot: agent notes

Personal macOS todo app. Swift 6 and SwiftUI on SwiftPM, SwiftData for storage, local only: no sync, no accounts.

**Read [README.md](README.md) first**: repo map, commands, and the invariants that must not be broken. Then:

- [docs/PLAN.md](docs/PLAN.md): the spec, the milestones (section 13) and what is out of scope
- [docs/RESEARCH.md](docs/RESEARCH.md): the shortcut map (Part 2) and the HIG checklist (Part 3)
- [docs/DECISIONS.md](docs/DECISIONS.md): why things are the way they are; check before changing behaviour, newest entries win

## Working agreements

- Small commits per logical change; update the relevant doc in the same pass.
- New decisions go in `docs/DECISIONS.md` with a date, not buried in PLAN.md.
- **Unit tests first** (user rule, 2026-12-10). A new or changed rule goes into `packages/DootCore` as a plain type or function with its Swift Testing test, before or alongside the wiring: `ListState` for the main window's commands and undo, `CaptureDraft` for a new task's draft, and so on. The app layer stays thin: the SwiftData model and store, views, focus, the panel. A drive script only for what needs a real window (focus, key routing, the panel and activation, menus).
- `make test` after core changes, `make xcbuild` after touching `project.yml` or resources, `make open` to see the sandboxed build. Agents build with `make app APP=<scratch>/Doot.app`, never plain `make app`, `make open` or `make install`: those replace the bundle the user may be running.
- Dev runs never touch the real store: `make run` sets `DOOT_STORE`. Tests use an in-memory store.
- One dependency, `KeyboardShortcuts`, pinned to the same version in `apps/Doot/Package.swift` and `project.yml`.
- Scope is Mac-only: no server, no web app, no accounts.

## Where things stand

Milestones 0 to 6 are done (v1): the `TodoItem` model, the sidebar (Inbox, Today, Upcoming, Done, and Recently Deleted since 2026-12-10) with one home per task and counts, three statuses, due dates with the date popover, Overdue and In progress sections, the open-as-card editor, the capture panel on a global hotkey (`⌥Space`) and Settings, the date parser with the panel's date chip, all from the keyboard, links (paste, link chip, title fetch, ⌘O), and M6: search (`⌘F`), one plain-text note per task, the Appearance setting, the shortcuts window (`⌘/`) and `⌘0`. The local parts of M7 and M8 are done (2026-12-10): privacy manifest, `make store-shots` / `make site` (agents never run `make site`, `make archive` or `make upload`), seven real screenshots from `scripts/store-shots.drive`, and [docs/ICON.md](docs/ICON.md) for the final icon. What is left needs a person: see [STATUS.md](STATUS.md). Run `make check` (core tests plus drive scripts that assert) before committing; check UI changes with `make snapshots` and `make drive` (README, Test tools) and look at the PNGs. Status and the list of things only a person can check live in [docs/RELEASE.md](docs/RELEASE.md).
