# Doot: agent notes

Personal macOS todo app. Swift 6 and SwiftUI on SwiftPM, SwiftData for storage, local only: no sync, no accounts.

**Read [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) first**: the repo map, every `make` target, the test tools (snapshots, drive and its script steps, `make check`), where the data goes, and the invariants that must not be broken. The README is for visitors. Then:

- [docs/PLAN.md](docs/PLAN.md): the spec (data model, views, capture, date parsing, links), the milestones (section 13) and what is out of scope
- [docs/RESEARCH.md](docs/RESEARCH.md): the full shortcut map (Part 2) and the Human Interface Guidelines checklist (Part 3)
- [docs/DECISIONS.md](docs/DECISIONS.md): why things are the way they are; check before changing behaviour or reopening a design choice, newest entries win
- [docs/RELEASE.md](docs/RELEASE.md): what is done, what a person still has to check, and the release Playbook
- [docs/SITE.md](docs/SITE.md): the website at https://doot.amree.dev

## Agent rules

- Never run `make site`, `make archive` or `make upload`: a person runs those.
- Build the bundle with `make app APP=<scratch>/Doot.app` (then `make preflight APP=<same>`), never plain `make app`, `make open` or `make install`: they replace `apps/Doot/.build/Doot.app` or `/Applications/Doot.app`, which the user may be running.
- Never touch App Store Connect, and never make DNS or mail-routing changes ([docs/RELEASE.md](docs/RELEASE.md), [docs/PLAN.md](docs/PLAN.md) section 12).

## Working agreements

- Small commits per logical change; update the relevant doc in the same pass.
- New decisions go in `docs/DECISIONS.md` with a date, not buried in PLAN.md.
- **Unit tests first** (user rule, 2026-12-10). A new or changed rule goes into `packages/DootCore` as a plain type or function with its Swift Testing test, before or alongside the wiring: `ListState` for the main window's commands and undo, `CaptureDraft` for a new task's draft, and so on. The app layer stays thin: the SwiftData model and store, views, focus, the panel. A drive script only for what needs a real window (focus, key routing, the panel and activation, menus).
- `make test` after core changes, `make xcbuild` after touching `project.yml` or resources, `make open` to see the sandboxed build (agents: the scratch `APP=` path above).
- Dev runs never touch the real store: `make run` sets `DOOT_STORE`. Tests use an in-memory store.
- One dependency, `KeyboardShortcuts`, pinned to the same version in `apps/Doot/Package.swift` and `project.yml`.
- Scope is Mac-only: no server, no web app, no accounts.

## Where things stand

**1.0.0 (build 163) is in App Review** (submitted 2026-12-11); don't touch App Store Connect. **1.1 is built on `main`, unreleased** (2026-12-14, DECISIONS): the Inbox holds only tasks not yet sorted; **Anytime** (`⌘4`) the undated ones sorted out of it (a stored `leftInbox` flag; a date given or cleared sets it); **All** (`⌘6`) every open task; Move to Anytime / Move to Inbox `⇧⌘M` and drag onto the sidebar; views are `⌘1`–`⌘7` (Inbox, Today, Upcoming, Anytime, Done, All, Recently Deleted); the link popover (`⌘L`) and the property standard (PLAN 3.5); manual order by drag and `⌥⌘↑`/`⌥⌘↓` (`sortIndex`); Linear's keys (`⌘K` search, `⌥⌘1`–`⌥⌘3` status, `S`/`⇧⌘S` status popover, `⌘D`/`⇧⌘D` dates, `G` `I`/`E`/`X`; DECISIONS 2026-12-14). Don't run or ask for `make site` until 1.1 is approved ([docs/RELEASE.md](docs/RELEASE.md)).

Milestones 0 to 6 are done (v1): the `TodoItem` model, the sidebar (Inbox, Today, Upcoming, Done, and Recently Deleted since 2026-12-10: 30 days, `⌘⌫` recovers, permanent deletes ask first; 1.1 adds Anytime and All) with one home per task and counts, three statuses, due dates with the date popover, Overdue and In progress sections, the open-as-card editor, the capture panel on a global hotkey (`⌥Space`) and Settings, the date parser with the panel's date chip, all from the keyboard, links (paste, link chip, title fetch, ⌘O), and M6: search (`⌘F`), one plain-text note per task, the Appearance setting, the shortcuts window (`⌘/`) and `⌘0`. The local parts of M7 and M8 are done (2026-12-10): privacy manifest, `make store-shots`, seven real screenshots from `scripts/store-shots.drive`, and the final layered icon (2026-12-11, [docs/ICON.md](docs/ICON.md)). The release tooling is in (2026-12-11): `make preflight` (release checks on a built .app), `make archive` (team-signed .pkg, then `preflight --store`) and `make upload` (to App Store Connect); only `preflight` has been run. The website (https://doot.amree.dev, `web/`, deployed with `make site`) is being built; see [docs/SITE.md](docs/SITE.md). Version 1.0.0, [CHANGELOG.md](CHANGELOG.md). What is left needs a person: see [STATUS.md](STATUS.md). Run `make check` (core tests plus drive scripts that assert) before committing; check UI changes with `make snapshots` and `make drive` ([docs/DEVELOPMENT.md](docs/DEVELOPMENT.md), Test tools) and look at the PNGs. Status and the list of things only a person can check live in [docs/RELEASE.md](docs/RELEASE.md).
