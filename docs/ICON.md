# App icon: making the final Doot.icon

The shipped `apps/Doot/Sources/Doot/Resources/Doot.icon` is a placeholder written
by hand (M0). It compiles, and the built app shows it crisply at every size
(checked 2026-12-10: Finder sizes 16, 32, 48, 64, 128 and 256 pt from the built
bundle's `Assets.car`). It has a solid pale fill, no dark background, and its
glass settings are guesses. This file is the recipe for the real one (PLAN 11,
concept 1: the two glass beads), in Icon Composer, by a person.

Labels marked ✓ were found in Icon Composer's binary (Xcode 27.2), without
launching it: as text ("Show Preview Strip", "Solid Color Background", Default,
Dark, Specular, Liquid Glass), as appearance names (Tinted and Clear, Light and
Dark), or only as inspector names (Fill, Shadow, Translucency inspectors). The
app has no string tables, so exact wording and menu paths are unconfirmed.

## What you need

- Icon Composer: `/Applications/Xcode.app/Contents/Applications/Icon Composer.app`.
- The master: `design/icon.svg` (1024 canvas, icon shape inset 100, radius 186).
- The two layers, already exported on the full 1024 canvas so they keep their
  place: `Doot.icon/Assets/bead-left.svg` (circle r 152 at 344, 496) and
  `bead-right.svg` (r 152 at 680, 536). They match the master. Do not use the
  master's `background` group as a layer.

## The beads are already moved apart (2026-12-11)

At 16 and 32 px the original beads (centres 352 and 672) touched. PLAN 11 step 5
says to move them apart if they merge. 348 / 676 (a 24 px gap at 1024) still
shared a half-tone column at 32 px, so the beads now sit at **344 / 680** (a
32 px gap) in `design/icon.svg`, `web/img/icon.svg` (and `web/favicon.png`) and
both layer SVGs. Rendered with `qlmanage -t` and `sips` at 16, 32, 128 and 512:
two clear shapes from 32 px up; at 16 px they are two blobs joined by one
half-tone pixel, which only a bigger gap or smaller beads would fix. Re-check
at 16 and 32 px in Icon Composer's preview strip once the glass is on.

## Steps

1. **New document.** Open Icon Composer, File > New. Turn on **Show Preview
   Strip** ✓ (toolbar), so all six renderings stay visible while you work.
2. **Background.** Select the document (the top item in the sidebar) and open
   the **Fill** ✓ inspector:
   - Default (light): a gradient (not **Solid Color Background** ✓), vertical,
     top #FBFBFF, bottom #E4E4F3.
   - Dark ✓: switch the appearance to Dark and set the gradient to #2C2C3A on top,
     #15151C at the bottom. (The placeholder has no dark fill, which is why it
     stays pale in dark mode.)
3. **Layers.** Drag `bead-left.svg` and `bead-right.svg` into the sidebar. Put
   both in **one group**, with bead-right above bead-left.
4. **Bead colour.** Select each layer: fill #5B5BD6 for Default; in Dark ✓,
   #7C7CF0.
5. **Glass on the group.** Select the group:
   - Liquid Glass ✓ on.
   - **Specular** ✓ on.
   - Blur: small.
   - **Translucency** ✓: low (about 0.2), so the beads stay solid indigo. The
     placeholder's 0.5 makes them look washed out at 128 px.
   - **Shadow** ✓: Neutral, opacity about 0.5 (the placeholder's value is fine).
6. **Clear and tinted.** Leave them to the system. Look at Clear Light, Clear
   Dark, Tinted Light and Tinted Dark ✓ in the preview strip: the two beads must
   stay two shapes in each.
7. **Check six renderings at three sizes.** Default, Dark, Clear Light, Clear
   Dark, Tinted Light, Tinted Dark, each at 1024, 128 and 32 px. Compare with the
   canvas's "App icon" frame (PLAN 11).
8. **Save** as `Doot.icon`, replacing
   `apps/Doot/Sources/Doot/Resources/Doot.icon` (it is a folder: replace the
   whole folder, keeping the name). Both build paths pick it up by that name:
   `make app` passes it to `actool --app-icon Doot`, and `project.yml` sets
   `ASSETCATALOG_COMPILER_APPICON_NAME: Doot`.

## Check it in the built app

```sh
make test && make xcbuild                      # the .icon compiles through Xcode
make app APP=/tmp/doot-icon/Doot.app           # and through actool, without touching your running copy
open -R /tmp/doot-icon/Doot.app                # Finder: icon view, sizes 16 to 512 (⌘J)
```

Then `make install` and look at the Dock in light, dark, and with
System Settings > Appearance > Icon & widget style set to Clear and to Tinted.
Commit the new `Doot.icon` folder.

## If something goes wrong

- **actool fails on the new file.** Compare its `icon.json` with the placeholder's
  (same top-level keys: `fill`, `groups`, `supported-platforms` with `macOS`).
  Icon Composer may add keys the Makefile's actool call does not know; `make
  xcbuild` is the reference build.
- **The Dock shows the old icon.** The icon cache: `killall Dock` after
  installing.
