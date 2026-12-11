# App icon: Doot.icon

The shipped icon is `apps/Doot/Sources/Doot/Resources/Doot.icon`, an Icon
Composer document written as files (2026-12-11), not saved from the Icon
Composer GUI. It is PLAN 11's concept 1, the two glass beads, with the left bead
half filled. The flat master is `design/icon.svg`; a 1024 px render of the
compiled light icon is `design/icon-1024.png`.

## What is in the bundle

`Doot.icon/` is a folder with `icon.json` and `Assets/`:

| Layer (top first) | File | Shape |
|---|---|---|
| bead-right | `bead-right.svg` | circle r 152 at (696, 536) |
| bead-left-fill | `bead-left-fill.svg` | lower half of the left bead |
| bead-left | `bead-left.svg` | circle r 152 at (328, 496) |

Each SVG is on the full 1024 canvas, so it keeps its place. The colour in the
SVGs is ignored: every layer sets its own fill in `icon.json`.

`icon.json`:

- **Background** (`fill-specializations`): vertical `linear-gradient`. Light
  #FBFBFF to #E4E4F3; dark (`"appearance" : "dark"`) #2C2C3A to #15151C.
- **One group** holding the three layers: `"specular" : true`,
  `"lighting" : "combined"` (one glass piece, not three), `"blur-material" : 0.2`,
  `translucency` 0.2 (the beads stay solid indigo), `shadow` neutral 0.5.
- **Each layer**: `"glass" : true` and three fills:
  - default: indigo #5B5BD6 (the left bead's empty half at 42 % alpha);
  - `dark`: #7C7CF0 (empty half at 35 %);
  - `tinted`: white (empty half at 35 %). The system uses it for Tinted and
    for Clear; with the indigo default, Tinted Dark beads were nearly invisible.

The keys come from Icon Composer's own framework
(`IconComposerFoundation`'s strings: `fill-specializations`, `linear-gradient`,
`orientation`/`start`/`stop`, `glass`, `specular`, `lighting`, `blur-material`,
`appearance` values `dark` and `tinted`). Each was checked by rendering: change
it and the picture changes.

## Bead spacing

The beads sit at **328 / 696** (a 64 px gap at 1024). In `ictool`'s 16 px
render at 344 / 680 the glass rims met and no column between the beads came
near the background; at 328 / 696 there is a background-coloured column, in
Default and Dark. The compiled 16 px in `Doot.icns` (light) draws the tile
smaller, so there the gap is a half-tone column (grey about 190 between beads
about 100 and a background about 245): two shapes, not a clean pixel. Widening
further would crowd the tile's edges.

## Render and check without the GUI

Icon Composer ships a command-line renderer, the same one the app uses:

```sh
ICTOOL="/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool"
for r in Default Dark TintedLight TintedDark ClearLight ClearDark; do
  "$ICTOOL" apps/Doot/Sources/Doot/Resources/Doot.icon --export-image \
    --output-file /tmp/doot-$r.png --platform macOS --rendition $r \
    --width 1024 --height 1024 --scale 1
done
```

Look at each rendition at 1024, 128, 32 and 16 px: the beads must stay two
shapes, and the left one must read as half full.

Then check it compiles through both build paths, and that the built app carries
all three variants:

```sh
make xcbuild                                   # Xcode's path
make app APP=/tmp/doot-icon/Doot.app           # actool's path, without touching your running copy
xcrun assetutil --info /tmp/doot-icon/Doot.app/Contents/Resources/Assets.car \
  | grep -E 'NSAppearanceNameAqua|NSAppearanceNameDarkAqua|ISAppearanceTintable'
iconutil -c iconset -o /tmp/doot-icon/icns.iconset /tmp/doot-icon/Doot.app/Contents/Resources/Doot.icns   # light, 16 to 256
```

Both paths produce the same `Doot.icns`. Dark, tinted and clear are stored as
vector stacks in `Assets.car` and drawn by the system, so `ictool` is the way to
see them before installing.

## Tweaking it in Icon Composer later

Not tried yet (no GUI was opened): open the folder in Icon Composer
(`open -a "Icon Composer" apps/Doot/Sources/Doot/Resources/Doot.icon`, or
double-click it in Finder). Expect the group and the three layers in the
sidebar; **Show Preview Strip** (a label found in the app's binary) shows all
six renderings, and the appearance switcher should edit the matching
`*-specializations` entry. Save in place; Icon Composer will likely rewrite
`icon.json` with more keys (positions, colour spaces). Both builds read it by
name: `make app` passes it to `actool --app-icon Doot`, and `project.yml` sets
`ASSETCATALOG_COMPILER_APPICON_NAME: Doot`. Run `make xcbuild` and the `make app`
line above after saving.

If the beads move, change them in all of: the three layer SVGs, `design/icon.svg`,
`web/img/icon.svg`, and `web/favicon.png` (a flat render of the SVG:
`magick -background none -density 96 web/img/icon.svg -resize 256x256 -depth 8 web/favicon.png`).

## Still worth a person's eye

- The Dock in light, dark, and with System Settings > Appearance > Icon & widget
  style set to Clear and to Tinted (`make install`, then `killall Dock` if the
  old icon shows).
- The half-filled bead: PLAN 11 had ruled out a half fill because the app's In
  progress glyph is `circle.lefthalf.filled` and the HIG warns against
  replicating interface elements. The icon's split is horizontal (a bead half
  full), not the glyph's vertical split, but App Review could still read it as
  a UI element.
