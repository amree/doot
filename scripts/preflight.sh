#!/bin/bash
# Release preflight: checks a built Doot.app before it goes to App Store Connect.
# Usage: scripts/preflight.sh [--store] [path/to/Doot.app]   (default: make app's output)
#   --store: the app App Store Connect gets (make archive, on the exported .pkg's
#   app). Also requires the team's identifier entitlements, a distribution
#   signer and embedded.provisionprofile, which an ad-hoc make app build lacks.
# Prints ✓/✗ per check; exits 1 if any check fails.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STORE=0; [ "${1-}" = "--store" ] && { STORE=1; shift; }
APP="${1-$ROOT/apps/Doot/.build/Doot.app}"   # an empty argument fails, never falls back
PLIST="$APP/Contents/Info.plist"
BIN="$APP/Contents/MacOS/Doot"
fails=0

ok()  { echo "✓ $1"; }
bad() { echo "✗ $1"; fails=$((fails + 1)); }
check() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$name"; else bad "$name"; fi; }
key() { /usr/libexec/PlistBuddy -c "Print :$1" "$PLIST" 2>/dev/null; }
yml() { sed -n "s/^ *$1: *\"\{0,1\}\([^\"]*\)\"\{0,1\}$/\1/p" "$ROOT/project.yml" | head -1; }
TEAM="$(yml DEVELOPMENT_TEAM)"; WANT_ID="$(yml PRODUCT_BUNDLE_IDENTIFIER)"

[ -d "$APP" ] || { echo "✗ no app at $APP"; exit 1; }
echo "Preflight$([ $STORE = 1 ] && echo ' (store)'): $APP"

# Entitlements: sandbox and network.client, both true. A store export also
# carries the application and team identifiers: allowed by default, required
# (with the team's values) under --store. Anything else fails.
ents="$(codesign -d --entitlements - --xml "$APP" 2>/dev/null)"
keys="$(printf '%s' "$ents" | plutil -convert json -o - - 2>/dev/null | \
  STORE=$STORE TEAM="$TEAM" WANT_ID="$WANT_ID" /usr/bin/python3 -c '
import json, os, sys
d = json.load(sys.stdin)
ids = {"com.apple.application-identifier": os.environ["TEAM"] + "." + os.environ["WANT_ID"],
       "com.apple.developer.team-identifier": os.environ["TEAM"]}
need = {"com.apple.security.app-sandbox": True, "com.apple.security.network.client": True}
if os.environ["STORE"] == "1": need.update(ids)
extra = sorted(set(d) - set(need) - set(ids))
missing = [k for k, v in need.items() if d.get(k) != v]
print(" ".join(["missing:" + k for k in missing] + ["extra:" + k for k in extra]) or "ok")
' 2>/dev/null)"
if [ "$keys" = "ok" ]; then
  [ $STORE = 1 ] && ok "entitlements: app-sandbox, network.client and team $TEAM's identifiers" \
                 || ok "entitlements: app-sandbox and network.client only"
else bad "entitlements: ${keys:-unsigned or unreadable}"; fi

if [ $STORE = 1 ]; then
  check "signature verifies (codesign --verify --strict)" codesign --verify --deep --strict "$APP"
  signer="$(codesign -dvv "$APP" 2>&1 | sed -n 's/^Authority=//p' | head -1)"
  case "$signer" in
    "Apple Distribution: "*"($TEAM)"|"3rd Party Mac Developer Application: "*"($TEAM)") ok "signer: $signer" ;;
    *) bad "signer '${signer:-none}', want Apple Distribution for team $TEAM" ;;
  esac
  check "embedded.provisionprofile present" test -f "$APP/Contents/embedded.provisionprofile"
fi

# Hardened runtime: the code signature's runtime flag.
check "hardened runtime" sh -c "codesign -dv '$APP' 2>&1 | grep -q 'flags=.*runtime'"

check "PrivacyInfo.xcprivacy present and a valid plist" plutil -lint "$APP/Contents/Resources/PrivacyInfo.xcprivacy"

# Info.plist keys.
id="$(key CFBundleIdentifier)"
[ -n "$WANT_ID" ] && [ "$id" = "$WANT_ID" ] && ok "CFBundleIdentifier $id, as in project.yml" || bad "CFBundleIdentifier '$id' vs project.yml '$WANT_ID'"
# The version: Info.plist is the source; project.yml's MARKETING_VERSION and
# CHANGELOG.md's newest heading must say the same (DECISIONS 2026-12-11).
v="$(key CFBundleShortVersionString)"; mv="$(yml MARKETING_VERSION)"
cv="$(sed -n 's/^## \([0-9][0-9.]*\).*/\1/p' "$ROOT/CHANGELOG.md" 2>/dev/null | head -1)"
if [[ "$v" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] && [ "$v" = "$mv" ] && [ "$v" = "$cv" ]; then
  ok "CFBundleShortVersionString $v = project.yml MARKETING_VERSION = CHANGELOG"
else bad "version: Info.plist '$v', project.yml '$mv', CHANGELOG '$cv' must match"; fi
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
# Present and named, not every size: fine while one Doot.icon makes them all.
icon="$(key CFBundleIconName)"; icns="$(key CFBundleIconFile)"
car="$APP/Contents/Resources/Assets.car"
if [ -n "$icon" ] && [ -f "$car" ] && assetutil --info "$car" 2>/dev/null | grep -q "\"Name\" : \"$icon\""; then
  ok "app icon '$icon' in Assets.car"
elif [ -n "$icns" ] && [ -f "$APP/Contents/Resources/${icns%.icns}.icns" ]; then
  ok "app icon ${icns%.icns}.icns"
else bad "app icon not found (CFBundleIconName '$icon', CFBundleIconFile '$icns')"; fi

# The links' service marks (DECISIONS 2026-12-14): a renamed or dropped imageset
# would silently fall back to the chain, so every one must be in Assets.car.
info="$( [ -f "$car" ] && assetutil --info "$car" 2>/dev/null )"
missing=""
for s in github basecamp googledocs googlesheets googleslides linear slack; do
  grep -q "\"Name\" : \"service-$s\"" <<<"$info" || missing="$missing service-$s"
done
[ -z "$missing" ] && ok "service icons in Assets.car (7)" || bad "service icons missing from Assets.car:$missing"
[ -f "$APP/Contents/Resources/THIRD-PARTY-NOTICES.md" ] && ok "THIRD-PARTY-NOTICES.md in Resources" \
  || bad "THIRD-PARTY-NOTICES.md missing from Contents/Resources"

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
