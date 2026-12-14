# Assembles the SwiftPM-built executable into an .app bundle and signs it.
# Signs ad hoc by default. To use your own certificate: make IDENTITY="Apple Development"
#
#   make install   builds the app you use and copies it to /Applications
#   make run       builds a separate "NoSignal Dev" copy for development and opens it
#   make notarize  builds the app to distribute, notarized and zipped
IDENTITY ?= -
APP_NAME ?= NoSignal
BUNDLE_ID ?= dev.ryotai.nosignal
# Spotlight skips folders whose names end in .noindex, so the built copies stay out of
# Spotlight and launcher results (such as Alfred) and only the installed app shows up
APP_DIR := build/apps.noindex
APP = $(APP_DIR)/$(APP_NAME).app
ZIP := build/NoSignal.zip
# The development copy gets its own bundle ID, so its settings, hotkeys and
# login item never mix with the installed app's
DEV_NAME := NoSignal Dev
DEV_BUNDLE_ID := dev.ryotai.nosignal.dev
# The version comes from the latest v* tag, and the build number counts the v* tags, so a
# release needs no commit that bumps Info.plist. Untagged builds get the latest tag's version
VERSION ?= $(shell git describe --tags --abbrev=0 --match 'v*' 2>/dev/null | sed 's/^v//')
BUILD ?= $(shell git tag --list 'v*' --merged HEAD | wc -l | tr -d ' ')
# For notarization. PROFILE is the name saved with xcrun notarytool store-credentials.
# CI passes NOTARY_AUTH with an App Store Connect API key instead
DEVELOPER_ID ?= Developer ID Application
PROFILE ?= notarytool
NOTARY_AUTH ?= --keychain-profile "$(PROFILE)"
CODESIGN_FLAGS ?=

.PHONY: app install run notarize clean

app:
	swift build -c release
	rm -rf "$(APP)"
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Resources"
	cp Info.plist "$(APP)/Contents/Info.plist"
	/usr/libexec/PlistBuddy \
		-c "Set :CFBundleIdentifier $(BUNDLE_ID)" \
		-c "Set :CFBundleName '$(APP_NAME)'" \
		-c "Set :CFBundleShortVersionString $(or $(VERSION),0.0.0)" \
		-c "Set :CFBundleVersion $(or $(BUILD),0)" \
		"$(APP)/Contents/Info.plist"
	cp Resources/AppIcon.icns "$(APP)/Contents/Resources/AppIcon.icns"
	# macOS 26 and later read the layered icon from Assets.car (CFBundleIconName) and can
	# restyle it Dark, Tinted or Clear; older systems keep using AppIcon.icns.
	# actool also writes its own AppIcon.icns, which is dropped in favor of ours.
	# It needs absolute paths: it resolves relative ones against another working directory
	rm -rf build/icon && mkdir -p build/icon
	xcrun actool "$(CURDIR)/Resources/AppIcon.icon" --compile "$(CURDIR)/build/icon" --platform macosx \
		--minimum-deployment-target 13.0 --app-icon AppIcon \
		--output-partial-info-plist "$(CURDIR)/build/icon/partial.plist" >/dev/null
	cp build/icon/Assets.car "$(APP)/Contents/Resources/Assets.car"
	BIN="$$(swift build -c release --show-bin-path)" && \
		cp "$$BIN/NoSignal" "$(APP)/Contents/MacOS/NoSignal" && \
		cp -R "$$BIN"/*.bundle "$(APP)/Contents/Resources/"
	codesign --force --options runtime $(CODESIGN_FLAGS) --sign "$(IDENTITY)" "$(APP)"

install: app
	rm -rf /Applications/NoSignal.app
	cp -R "$(APP)" /Applications/NoSignal.app

# Quits the running development copy and waits for it to exit before rebuilding,
# because open only brings a running one forward
run:
	pkill -f "$(DEV_NAME).app/Contents/MacOS/NoSignal" || true
	while pgrep -f "$(DEV_NAME).app/Contents/MacOS/NoSignal" >/dev/null; do sleep 0.1; done
	$(MAKE) app APP_NAME="$(DEV_NAME)" BUNDLE_ID=$(DEV_BUNDLE_ID)
	open "$(APP_DIR)/$(DEV_NAME).app"

# Signs with Developer ID, submits to Apple, staples the ticket, and makes the zip to distribute
notarize:
	$(MAKE) app IDENTITY="$(DEVELOPER_ID)" CODESIGN_FLAGS=--timestamp
	ditto -c -k --keepParent "$(APP)" $(ZIP)
	xcrun notarytool submit $(ZIP) $(NOTARY_AUTH) --wait
	xcrun stapler staple "$(APP)"
	ditto -c -k --keepParent "$(APP)" $(ZIP)

clean:
	rm -rf .build build
