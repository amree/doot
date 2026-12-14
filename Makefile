APP_DIR  := apps/Doot
CORE_DIR := packages/DootCore
RES      := $(APP_DIR)/Sources/Doot/Resources
APP      := $(APP_DIR)/.build/Doot.app
# Debug runs never touch the real store: DOOT_STORE is honoured in debug builds only.
DEV_STORE ?= $(CURDIR)/.build/dev/Doot.store
# Untracked local settings: ASC_OP, the 1Password item make upload reads.
-include .env.local

.PHONY: build test run app preflight open install xcodeproj xcbuild archive upload asc-check snapshots drive check store-shots site clean

build: ## debug build of the app
	cd $(APP_DIR) && swift build

test: ## run core tests, then the app's mapping tests
	cd $(CORE_DIR) && swift test
	cd $(APP_DIR) && swift test

run: ## run the app unbundled and unsandboxed (dev) on a throwaway store; Ctrl-C quits it
	cd $(APP_DIR) && swift build && DOOT_STORE=$(DEV_STORE) exec .build/debug/Doot

snapshots: ## render every screen, light + dark, to SNAP_DIR (default .build/snapshots)
	cd $(APP_DIR) && swift build
	$(APP_DIR)/.build/debug/Doot --snapshots $(or $(SNAP_DIR),$(CURDIR)/.build/snapshots)

# The unbundled binary has no asset catalog, so selection draws in the system
# blue. For the real indigo accent: make xcbuild && make drive DRIVE_BIN=$(XCODE_DEBUG_BIN)
XCODE_DEBUG_BIN := .build/xcode/Build/Products/Debug/Doot.app/Contents/MacOS/Doot
DRIVE_BIN ?= $(APP_DIR)/.build/debug/Doot
# The Xcode bundle restores its last windows; after a script closed the main
# window it relaunched with none. Drive always starts from a fresh window.
DRIVE_ARGS := -ApplePersistenceIgnoreState YES

drive: ## run a key-press script inside the app, print the state after each step (SCRIPT=scripts/screenshots.drive)
	cd $(APP_DIR) && swift build
	mkdir -p .build/drive
	$(DRIVE_BIN) --drive $(or $(SCRIPT),scripts/screenshots.drive) $(DRIVE_ARGS)

CHECK_STORE := $(CURDIR)/.build/check/Doot.store

check: test ## core tests, then every drive script in scripts/check (each must pass its expect steps)
	cd $(APP_DIR) && swift build
	@set -e; for s in scripts/check/*.drive; do \
	  echo "== $$s"; $(DRIVE_BIN) --drive $$s $(DRIVE_ARGS) > .build/check.log 2>&1 || { cat .build/check.log; echo "FAILED: $$s"; exit 1; }; \
	done
	@# Relaunch: each part quits with ⌘Q; the next launch reads the same store.
	@rm -rf $(dir $(CHECK_STORE)); set -e; for s in scripts/check/relaunch/*.drive; do \
	  echo "== $$s"; DOOT_STORE=$(CHECK_STORE) $(DRIVE_BIN) --drive $$s $(DRIVE_ARGS) > .build/check.log 2>&1 || { cat .build/check.log; echo "FAILED: $$s"; exit 1; }; \
	done
	@echo "make check: all drive scripts passed"

# Build number = commit count: always rises, which App Store Connect requires.
# The user-facing version is CFBundleShortVersionString in Info.plist.
BUILD_NUMBER := $(shell git rev-list --count HEAD)

app: ## assemble sandboxed, ad-hoc signed Doot.app
	cd $(APP_DIR) && swift build -c release
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp $(RES)/Info.plist $(APP)/Contents/Info.plist
	plutil -replace CFBundleVersion -string $(BUILD_NUMBER) $(APP)/Contents/Info.plist
	# Xcode's asset step, by hand: Assets.car (accent colour, icon) and Doot.icns,
	# plus the Info.plist keys that name them.
	xcrun actool $(RES)/Assets.xcassets $(RES)/Doot.icon --compile $(APP)/Contents/Resources \
	  --platform macosx --minimum-deployment-target 27.0 --app-icon Doot --accent-color AccentColor \
	  --output-partial-info-plist $(APP_DIR)/.build/assets.plist > /dev/null
	/usr/libexec/PlistBuddy -c "Merge $(APP_DIR)/.build/assets.plist" $(APP)/Contents/Info.plist
	# SwiftPM resource bundles (KeyboardShortcuts' strings): Bundle.module looks in Contents/Resources.
	cp -R $(APP_DIR)/.build/release/*.bundle $(APP)/Contents/Resources/
	cp $(RES)/PrivacyInfo.xcprivacy $(APP)/Contents/Resources/
	cp THIRD-PARTY-NOTICES.md $(APP)/Contents/Resources/
	cp $(APP_DIR)/.build/release/Doot $(APP)/Contents/MacOS/Doot
	codesign --force --sign - --options runtime --entitlements $(RES)/Doot.entitlements $(APP)
	codesign --verify --deep --strict $(APP)
	@echo "Built $(APP)"

preflight: ## release checks on a built .app: make app APP=<scratch> && make preflight APP=<scratch>
	scripts/preflight.sh $(APP)

open: app ## build the .app, quit a running copy, and launch the new build
	# `open` only brings an already-running Doot to the front, so the new build
	# would never start. Quit the old copy first (waits up to 5 s), then launch.
	-pkill -x Doot; for i in 1 2 3 4 5 6 7 8 9 10; do pgrep -x Doot >/dev/null || break; sleep 0.5; done
	open $(APP)

install: app ## install to /Applications and relaunch
	-pkill -x Doot
	rm -rf /Applications/Doot.app
	cp -R $(APP) /Applications/Doot.app
	open /Applications/Doot.app

xcodeproj: ## regenerate Doot.xcodeproj from project.yml
	xcodegen generate

xcbuild: xcodeproj ## unsigned Debug build through Xcode: checks that project.yml still builds
	xcodebuild -project Doot.xcodeproj -scheme Doot -configuration Debug \
	  -destination 'platform=macOS' -derivedDataPath .build/xcode CODE_SIGNING_ALLOWED=NO build

# Signing uses the Apple ID signed in to Xcode (Settings → Apple Accounts).
# Upload uses an App Manager API key: the .p8 in ~/.appstoreconnect/private_keys,
# its Key ID and Issuer ID in 1Password. Which item is set in the untracked
# .env.local (ASC_OP, see .env.local.example), so the repo never names it. upload's
# recipe shell reads them, so `make -n upload` never calls op. Set ASC_KEY_ID and
# ASC_ISSUER (env or command line) to skip op.
# Not run by agents: both reach Apple (docs/RELEASE.md, Playbook).
ARCHIVE := .build/Doot.xcarchive

archive: xcodeproj ## build a signed Mac App Store .pkg into .build/export, then preflight the app inside it
	# Downloaded files carry com.apple.quarantine, which App Store Connect rejects (ITMS-91109).
	# Only files that carry the flag, and only our own sources: SwiftPM's checkouts
	# under .build are read-only, so a blanket `xattr -dr` fails and stops make.
	find $(APP_DIR)/Sources packages/DootCore/Sources -xattrname com.apple.quarantine -exec xattr -d com.apple.quarantine {} +
	xcodebuild -project Doot.xcodeproj -scheme Doot \
	  -configuration Release -destination 'platform=macOS' \
	  -archivePath $(ARCHIVE) -allowProvisioningUpdates \
	  CURRENT_PROJECT_VERSION=$(BUILD_NUMBER) archive
	rm -rf .build/export
	xcodebuild -exportArchive -archivePath $(ARCHIVE) \
	  -exportOptionsPlist ExportOptions.plist -exportPath .build/export -allowProvisioningUpdates
	# Preflight the app inside the exported .pkg, the one App Store Connect gets:
	# the archive's own copy has no team identifiers and no provisioning profile;
	# export adds them and re-signs it for distribution, which --store requires.
	pkgutil --expand-full .build/export/*.pkg .build/export/pkg
	scripts/preflight.sh --store "$$(find .build/export/pkg -name Doot.app -type d -prune | head -1)"

upload: asc-check archive ## send the .pkg to App Store Connect (TestFlight)
	xcrun altool --upload-app -t macos -f .build/export/*.pkg \
	  --apiKey "$${ASC_KEY_ID:-$$(op read '$(ASC_OP)/Key ID')}" \
	  --apiIssuer "$${ASC_ISSUER:-$$(op read '$(ASC_OP)/Issuer ID')}"

# Before archive, so a missing setting stops upload in a second, not after the build.
asc-check:
	@[ -n "$(ASC_OP)" ] || [ -n "$$ASC_KEY_ID" -a -n "$$ASC_ISSUER" ] || \
	  { echo "make upload: set ASC_OP in .env.local (see .env.local.example), or ASC_KEY_ID and ASC_ISSUER"; exit 1; }

# Not run by agents: the first deploy creates the doot.amree.dev DNS record (RELEASE).
site: ## regenerate web/shortcuts.html from ShortcutMap, then deploy web/ to Cloudflare (wrangler.jsonc)
	python3 scripts/shortcuts-page.py
	npx -y wrangler@4 deploy

# Sources are real window captures of the demo store, light and dark:
# make xcbuild && make drive DRIVE_BIN=$(XCODE_DEBUG_BIN) SCRIPT=scripts/store-shots.drive
CHROME = /Applications/Google Chrome.app/Contents/MacOS/Google Chrome
store-shots: ## render docs/appstore/shots.html into 2880x1800 App Store screenshots
	mkdir -p docs/appstore/screenshots
	for n in 1 2 3 4 5 6 7; do "$(CHROME)" --headless=new --disable-gpu --hide-scrollbars \
	  --allow-file-access-from-files --window-size=1440,900 --force-device-scale-factor=2 \
	  --screenshot=docs/appstore/screenshots/$$n.png "file://$(CURDIR)/docs/appstore/shots.html?n=$$n"; done

clean:
	rm -rf $(APP_DIR)/.build $(CORE_DIR)/.build .build Doot.xcodeproj
