<p align="center">
  <img src="design/icon.svg" width="128" height="128" alt="Doot icon">
</p>

<h1 align="center">Doot</h1>

<p align="center">
  A minimal todo app for the Mac: press a hotkey in any app, type or paste a task,<br>
  and it lands in a list sorted by when it is due.
  <br><br>
  <a href="https://doot.amree.dev"><b>doot.amree.dev</b></a>
</p>

<p align="center">
  <img src="docs/appstore/screenshots/1.png" width="800" alt="Doot's main window">
</p>

## Features

- **Capture from anywhere**: `⌥Space` opens a small panel over any app; Return saves, Esc discards.
- **Dates in plain words**: "fri", "tomorrow", "dec 20" become the due date, shown as a removable chip.
- **Links**: paste a link and the task gets the page's title; `⌘O` opens it.
- **Views**: Inbox, Today, Upcoming and Done, with every open task in exactly one.
- **Recently Deleted** (`⌘5`): deleted tasks wait 30 days and can be recovered.
- **Tasks**: three statuses, a plain-text note, undo and redo for every change.
- **Search** (`⌘F`) over titles, notes and links.
- **Mac basics**: every command in the menu bar, a shortcuts window (`⌘/`), light and dark.

**Private:** sandboxed and local only. No account, no server, no sync, no analytics.

## Requirements

- macOS 27
- Xcode 27 (plus [XcodeGen](https://github.com/yonaskolb/XcodeGen) for the Xcode project)

## Build and run

```sh
make open     # build the sandboxed app and launch it
make test     # core tests, then the app's tests
make run      # debug build on a throwaway store; Ctrl-C quits
make install  # copy the app to /Applications and relaunch
```

Every other target, the test tools and the repo map: [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).

## Docs

| | |
|---|---|
| [PLAN](docs/PLAN.md) | The spec, the milestones and what is out of scope |
| [DECISIONS](docs/DECISIONS.md) | Why things are the way they are |
| [RELEASE](docs/RELEASE.md) | Release status and the playbook |
| [SITE](docs/SITE.md) | The website |
| [DEVELOPMENT](docs/DEVELOPMENT.md) | Repo map, commands, test tools, invariants |
| [CLAUDE.md](CLAUDE.md) | Notes for agents and contributors |
| [CHANGELOG](CHANGELOG.md) | What each version adds |
