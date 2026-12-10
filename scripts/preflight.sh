#!/bin/bash
# Release preflight: checks a built Doot.app before it goes to App Store Connect.
# Usage: scripts/preflight.sh [path/to/Doot.app]   (default: make app's output)
# Prints ✓/✗ per check; exits 1 if any check fails.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1-$ROOT/apps/Doot/.build/Doot.app}"   # an empty argument fails, never falls back
PLIST="$APP/Contents/Info.plist"
BIN="$APP/Contents/MacOS/Doot"
fails=0

ok()  { echo "✓ $1"; }
bad() { echo "✗ $1"; fails=$((fails + 1)); }
check() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$name"; else bad "$name"; fi; }
key() { /usr/libexec/PlistBuddy -c "Print :$1" "$PLIST" 2>/dev/null; }

[ -d "$APP" ] || { echo "✗ no app at $APP"; exit 1; }
echo "Preflight: $APP"

# Entitlements: sandbox and network.client, both true. A team-signed archive
# also carries the application and team identifiers; anything else fails.
ents="$(codesign -d --entitlements - --xml "$APP" 2>/dev/null)"
keys="$(printf '%s' "$ents" | plutil -convert json -o - - 2>/dev/null | /usr/bin/python3 -c '
import json, sys
d = json.load(sys.stdin)
allowed = {"com.apple.application-identifier", "com.apple.developer.team-identifier"}
need = ["com.apple.security.app-sandbox", "com.apple.security.network.client"]
extra = sorted(set(d) - set(need) - allowed)
missing = [k for k in need if d.get(k) is not True]
print(" ".join(["missing:" + k for k in missing] + ["extra:" + k for k in extra]) or "ok")
' 2>/dev/null)"
if [ "$keys" = "ok" ]; then ok "entitlements: app-sandbox and network.client only"
else bad "entitlements: ${keys:-unsigned or unreadable}"; fi

# Hardened runtime: the code signature's runtime flag.
check "hardened runtime" sh -c "codesign -dv '$APP' 2>&1 | grep -q 'flags=.*runtime'"

check "PrivacyInfo.xcprivacy present and a valid plist" plutil -lint "$APP/Contents/Resources/PrivacyInfo.xcprivacy"

# Info.plist keys.
want_id="$(sed -n 's/^ *PRODUCT_BUNDLE_IDENTIFIER: *//p' "$ROOT/project.yml" | head -1)"
id="$(key CFBundleIdentifier)"
[ "$id" = "dev.amree.doot.mac" ] && ok "CFBundleIdentifier $id" || bad "CFBundleIdentifier '$id', want dev.amree.doot.mac"
[ -n "$want_id" ] && [ "$id" = "$want_id" ] && ok "bundle ID matches project.yml ($want_id)" || bad "bundle ID '$id' vs project.yml '$want_id'"
v="$(key CFBundleShortVersionString)"
[[ "$v" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] && ok "CFBundleShortVersionString $v" || bad "CFBundleShortVersionString '$v'"
b="$(key CFBundleVersion)"
[[ "$b" =~ ^[0-9]+$ ]] && ok "CFBundleVersion $b (numeric)" || bad "CFBundleVersion '$b' is not numeric"
c="$(key LSApplicationCategoryType)"
[ "$c" = "public.app-category.productivity" ] && ok "LSApplicationCategoryType $c" || bad "LSApplicationCategoryType '$c'"
e="$(key ITSAppUsesNonExemptEncryption)"
[ "$e" = "false" ] && ok "ITSAppUsesNonExemptEncryption false" || bad "ITSAppUsesNonExemptEncryption '$e', want false"
cr="$(key NSHumanReadableCopyright)"
[ -n "$cr" ] && ok "NSHumanReadableCopyright" || bad "NSHumanReadableCopyright missing"
m="$(key LSMinimumSystemVersion)"
[ -n "$m" ] && ok "LSMinimumSystemVersion $m" || bad "LSMinimumSystemVersion missing"

# App icon: CFBundleIconName names an icon inside Assets.car, or CFBundleIconFile an icns.
icon="$(key CFBundleIconName)"; icns="$(key CFBundleIconFile)"
car="$APP/Contents/Resources/Assets.car"
if [ -n "$icon" ] && [ -f "$car" ] && assetutil --info "$car" 2>/dev/null | grep -q "\"Name\" : \"$icon\""; then
  ok "app icon '$icon' in Assets.car"
elif [ -n "$icns" ] && [ -f "$APP/Contents/Resources/${icns%.icns}.icns" ]; then
  ok "app icon ${icns%.icns}.icns"
else bad "app icon not found (CFBundleIconName '$icon', CFBundleIconFile '$icns')"; fi

# Debug-only switches must be compiled out. Scan all of Contents/MacOS: an
# Xcode Debug build keeps its code in Doot.debug.dylib.
# The three switches are 15 bytes or less, which optimised Swift keeps inline
# (no grep-able bytes), so they only catch an unoptimised build. The two long
# literals, from Debug/Drive.swift and Debug/Snapshots.swift, are what catch an
# optimised build with DEBUG on; keep them in step if those strings change.
for s in --drive --snapshots DOOT_STORE "drive: no main window" "acme/api#42 Crash on launch"; do
  if [ -f "$BIN" ] && ! grep -a -r -q -F -e "$s" "$APP/Contents/MacOS"; then ok "binary has no '$s'"
  else bad "binary contains '$s' (or is missing)"; fi
done

q="$(xattr -r "$APP" 2>/dev/null | grep -c com.apple.quarantine)"
[ "$q" = "0" ] && ok "no quarantine xattr" || bad "com.apple.quarantine on $q file(s)"

if [ "$fails" -eq 0 ]; then echo "Preflight passed."; else echo "Preflight failed: $fails check(s)."; exit 1; fi
