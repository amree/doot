APP_DIR  := apps/Doot
CORE_DIR := packages/DootCore
RES      := $(APP_DIR)/Sources/Doot/Resources
APP      := $(APP_DIR)/.build/Doot.app
# Debug runs never touch the real store: DOOT_STORE is honoured in debug builds only.
DEV_STORE ?= $(CURDIR)/.build/dev/Doot.store

.PHONY: build test run app open install xcodeproj xcbuild snapshots clean

build: ## debug build of the app
	cd $(APP_DIR) && swift build

test: ## run core tests
	cd $(CORE_DIR) && swift test

run: ## run the app unbundled and unsandboxed (dev) on a throwaway store; Ctrl-C quits it
	cd $(APP_DIR) && swift build && DOOT_STORE=$(DEV_STORE) exec .build/debug/Doot

snapshots: ## stub until M1: there is no screen with content to render yet
	@echo "make snapshots: not implemented yet (arrives with the first real screen, M1). Nothing rendered."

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
	cp $(APP_DIR)/.build/release/Doot $(APP)/Contents/MacOS/Doot
	codesign --force --sign - --options runtime --entitlements $(RES)/Doot.entitlements $(APP)
	codesign --verify --deep --strict $(APP)
	@echo "Built $(APP)"

open: app ## build the .app and launch it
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

clean:
	rm -rf $(APP_DIR)/.build $(CORE_DIR)/.build .build Doot.xcodeproj
