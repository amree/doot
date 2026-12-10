# Release tooling review

Reviewed `f9d227f..1465777` on 2026-12-11, and `scripts/preflight.sh` whole (most of it is `f9d227f` itself): preflight, `make archive` / `make upload`, the icon's bead spacing, 1.0.0 with CHANGELOG and What's New, STATUS and RELEASE. No drive script was run and Doot was not launched. `make archive` and `make upload` were read and dry-run only; `op` was never called.

Counts: 0 must fix, 5 should fix, 5 nits.

## What was checked and holds

- **Preflight on `make app`'s output** at `1465777`: all 18 checks pass (build 135). On the unsigned Xcode Debug build it fails on entitlements, runtime and the five debug strings. An empty path fails with "no app at".
- **A real team-signed export would not false-fail on what Xcode adds.** WorkedEnough's exported `.pkg` (same team, same `ExportOptions.plist`) was expanded into the scratchpad and Doot's preflight run on the app inside. Its entitlements are the app's own plus exactly `com.apple.application-identifier` and `com.apple.developer.team-identifier`, the two the script allows; the runtime flag reads `flags=0x10000(runtime)`, which the grep matches; no quarantine; `embedded.provisionprofile` sits in `Contents`, which no check trips on. The only failures were the ones that should differ between two apps (bundle ID, its own entitlements, no privacy manifest, no `Doot` binary).
- **The pkg layout.** `pkgutil --expand-full` gives `<bundle id>.pkg/Payload/<App>.app`; the Makefile's `find … -name Doot.app -type d -prune | head -1` finds that, and finds nothing else (`Symbolication` holds only `.symbols`). `.build/export/pkg` does not match `*.pkg`, so `make upload`'s glob still names one file.
- **Archive and upload match WorkedEnough's Makefile** line for line (quarantine strip, archive flags, `CURRENT_PROJECT_VERSION`, export, `altool`), plus `rm -rf .build/export` and the preflight. A failing preflight stops `make upload`, since `upload` depends on `archive`. `make -n archive` prints the expected seven commands and does not touch `op`.
- **The icon.** `design/icon.svg`, `web/img/icon.svg` and both layer SVGs have the beads at 344 / 680. Rendered with `rsvg-convert` and looked at enlarged: at 32 px two discs with a clear light column between them; at 16 px two blobs joined by one half-tone pixel. The icon compiled into `make app`'s `Doot.icns` shows the same: two shapes at 32 px (16@2x), nearly one at 16 px. That is what ICON.md says; the gap is 34 px at 1024, half a pixel at 16, so only smaller beads would separate them there.
- **What's New** is 388 characters and each line is true of the app at this commit. **CHANGELOG**: the shortcuts (⌘K, ⇧⌘K, ⇧⌘D, ⌘O, ⌘F, ⌘/, ⌘0 to ⌘5), "closing the window keeps Doot running", the link fetch (no cookies, `Accept: text/html`, local hosts refused, `LinkFetch.swift:27`, `:79`) and the Settings list were checked against the code. Two sentences are off (should-fix 4, nit 3).

## Should fix

### 1. Preflight cannot tell a store-signed app from an ad-hoc one
`scripts/preflight.sh:26`

The two identifier entitlements are allowed, not required, and nothing looks at the signer or the profile. So the run inside `make archive` passes on exactly what `make app` produces. WorkedEnough's archive shows the difference that matters: the copy inside the `.xcarchive` has no `application-identifier`, no `team-identifier` and no `embedded.provisionprofile`; the exported one has all three. As far as I know an app without them is refused for TestFlight (from memory, not looked up). If a future Xcode or a changed `ExportOptions.plist` exported such an app, preflight would print "passed" and the upload would fail later, by email.

Fix: a `--store` flag that `make archive` passes, requiring `com.apple.application-identifier` = `X39HY3TPLT.dev.amree.doot.mac`, `com.apple.developer.team-identifier` = `X39HY3TPLT`, `Contents/embedded.provisionprofile`, and `codesign --verify --strict`.

### 2. The version lives in three places and nothing compares them
`apps/Doot/Sources/Doot/Resources/Info.plist` (`CFBundleShortVersionString`), `project.yml` (`MARKETING_VERSION`), `CHANGELOG.md`

The plist's value is a literal, so `MARKETING_VERSION` does nothing. The Playbook says "keep them equal". Bump `project.yml` and the changelog for 1.0.1, forget the plist, and the build goes up as 1.0.0 again; App Store Connect then rejects it or files it under the wrong version. Fix: one preflight line comparing the plist's version with `project.yml`'s and with the first `## ` heading of CHANGELOG.

### 3. `make -n upload` calls `op read`
`Makefile:100`, `:101`

`?=` keeps the lookup lazy, but a dry run still expands the recipe, and `$(shell …)` runs in a dry run. Shown with a three-line Makefile in the scratchpad: `make -n` on a target that uses such a variable ran the shell command; with the variable given on the command line it did not. RELEASE says the targets were checked with "`make -n` only", and agents are told never to call `op`. Fix: say in the Makefile comment and the Playbook that the dry run is `make -n upload ASC_KEY_ID=x ASC_ISSUER=y`.

### 4. CHANGELOG: "undo and redo for every change in the main window"
`CHANGELOG.md` (Tasks)

Delete Immediately and Empty cannot be undone, and each clears the undo history; the line above it says so ("deleted for good"). Say "undo and redo for every change except a permanent delete".

### 5. `make app` replaces the bundle a person may be running
`Makefile:56` (`rm -rf $(APP)`), `Makefile:74` ("run make app first"), STATUS item 1

The user's Doot was running from `apps/Doot/.build/Doot.app` (started 10 Dec, 22:23) when I ran `make app` for this review, which deleted and rebuilt that bundle under it. The process stayed up, but its resources on disk are now another build's. The Playbook's step 2 already uses `APP=/tmp/doot-rc/Doot.app`; the Makefile's hint and STATUS do not. Fix: make the gate `make app APP=<scratch>` then `make preflight APP=<scratch>` wherever agents are told to run it, and add it to the overnight rules next to "never kill Doot by name".

## Nits

- `Makefile:114`, RELEASE step 3: the reason given for preflighting the export is that the archive's copy "carries the development signature (get-task-allow)". WorkedEnough's archive copy has no `get-task-allow`; what it lacks is the identifiers and the profile. The choice is right, the reason is not.
- `README.md`: "team-signed Release archive, preflight on it, export the .pkg" has the order backwards; preflight runs after the export, on the exported app.
- CHANGELOG: "can be recovered (⌘⌫), deleted for good, or emptied, each after a confirmation" reads as if Recover asks too. And "Each task lives in exactly one [view]", repeated in What's New: a task finished today is in its home view and in Done until midnight (PLAN 3.4 says "every open task").
- `scripts/preflight.sh:43`, `:44`: the bundle ID is checked twice, once against a literal and once against `project.yml`. The second is enough.
- `scripts/preflight.sh:59`: the icon check proves an icon is named and present, not that it has every size. Fine while the icon comes from one `.icon` file; say so in the comment.

## Not checked

- A team-signed Doot export does not exist yet, so the first `make archive` is still the real test of preflight. The evidence above is WorkedEnough's export.
- App Review's human checks (metadata, the recording, the review notes) are outside these commits.
