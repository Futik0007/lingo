# Slovo build helpers. DEVICE can be a name or UDID: make install DEVICE="iPhone"
DEVICE ?=
SCHEME = Slovo
DERIVED = build

.PHONY: project sim device install

project:
	xcodegen generate

sim: project
	xcodebuild -scheme $(SCHEME) -destination 'generic/platform=iOS Simulator' -derivedDataPath $(DERIVED) build | xcbeautify 2>/dev/null || xcodebuild -scheme $(SCHEME) -destination 'generic/platform=iOS Simulator' -derivedDataPath $(DERIVED) build -quiet

device: project
	xcodebuild -scheme $(SCHEME) -destination 'generic/platform=iOS' -derivedDataPath $(DERIVED) -allowProvisioningUpdates build -quiet

# Rebuild and reinstall on the phone (needed every 7 days with a free Apple ID).
install: device
	xcrun devicectl device install app --device "$(DEVICE)" $(DERIVED)/Build/Products/Debug-iphoneos/Slovo.app
