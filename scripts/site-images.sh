#!/bin/sh
# Rebuild web/img/*.png from the window captures in docs/appstore/src
# (scripts/store-shots.drive makes those). sips resizes and crops; pngquant
# recompresses, because sips alone writes PNGs about five times larger and its
# AVIF drops the transparent window corners. brew install pngquant.
#
#   <name>.png        the whole window: 1600 wide for the hero, 1200 for the rows
#   <name>-phone.png  the part that matters, 800 wide, for screens up to 600 px
set -eu
cd "$(dirname "$0")/.."
SRC=docs/appstore/src
OUT=web/img
command -v pngquant >/dev/null || { echo "needs pngquant (brew install pngquant)" >&2; exit 1; }

# name  width  phone crop in the 1800x1200 source: height width y x
while read -r name width ch cw cy cx; do
  for mode in light dark; do
    sips -Z "$width" "$SRC/$mode-$name.png" --out "$OUT/$mode-$name.png" >/dev/null
    sips -c "$ch" "$cw" --cropOffset "$cy" "$cx" "$SRC/$mode-$name.png" --out "$OUT/$mode-$name-phone.png" >/dev/null
    sips -Z 800 "$OUT/$mode-$name-phone.png" >/dev/null
  done
done <<EOF
capture   1600 340 1340 105 240
today     1200 900 1350 0 450
upcoming  1200 900 1350 0 450
card-link 1200 900 1350 0 450
EOF

pngquant --quality 70-90 --speed 1 --force --ext .png "$OUT"/light-*.png "$OUT"/dark-*.png
du -ch "$OUT"/*.png | tail -1
