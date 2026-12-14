# Assembles the SwiftPM-built executable into an .app bundle and signs it.
# Signs ad hoc by default. To use your own certificate: make IDENTITY="Apple Development"
IDENTITY ?= -
APP := build/NoSignal.app
ZIP := build/NoSignal.zip
# For notarization. PROFILE is the name saved with xcrun notarytool store-credentials
DEVELOPER_ID ?= Developer ID Application
PROFILE ?= notarytool
CODESIGN_FLAGS ?=

.PHONY: app install run notarize clean

app:
	swift build -c release
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp Info.plist $(APP)/Contents/Info.plist
	cp Resources/AppIcon.icns $(APP)/Contents/Resources/AppIcon.icns
	BIN="$$(swift build -c release --show-bin-path)" && \
		cp "$$BIN/NoSignal" $(APP)/Contents/MacOS/NoSignal && \
		cp -R "$$BIN"/*.bundle $(APP)/Contents/Resources/
	codesign --force --options runtime $(CODESIGN_FLAGS) --sign "$(IDENTITY)" $(APP)

install: app
	rm -rf /Applications/NoSignal.app
	cp -R $(APP) /Applications/NoSignal.app

run: app
	open $(APP)

# Signs with Developer ID, submits to Apple, staples the ticket, and makes the zip to distribute
notarize:
	$(MAKE) app IDENTITY="$(DEVELOPER_ID)" CODESIGN_FLAGS=--timestamp
	ditto -c -k --keepParent $(APP) $(ZIP)
	xcrun notarytool submit $(ZIP) --keychain-profile "$(PROFILE)" --wait
	xcrun stapler staple $(APP)
	ditto -c -k --keepParent $(APP) $(ZIP)

clean:
	rm -rf .build build
