#!/bin/bash
set -euo pipefail
mkdir -p artifacts
xcodebuild -project CortexAnimeNative.xcodeproj -scheme CortexAnimeNative -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -archivePath artifacts/CortexAnimeNative.xcarchive archive CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' | tee artifacts/archive.log
# 6.2: the product is CortexAnime, so the bundle directory is no longer named after the target.
# Find the single app bundle and read its executable name from the Info.plist instead of
# hardcoding a path that silently breaks (or worse, packages the wrong folder).
APPS=(artifacts/CortexAnimeNative.xcarchive/Products/Applications/*.app)
test "${#APPS[@]}" -eq 1
APP="${APPS[0]}"
BIN_NAME=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$APP/Info.plist")
WIDGET="$APP/PlugIns/CortexEpisodesWidget.appex/CortexEpisodesWidget"
test -f "$APP/$BIN_NAME"
test -f "$WIDGET"
test "$(basename "$APP")" = "CortexAnime.app"
/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$APP/Info.plist" | grep -qx 'CortexAnime'
# Fresh unique staging directory and ZIP: removed files cannot leak in from an older package.
# An existing output IPA is replaced only AFTER the new package passes validation.
PACKAGE=$(mktemp -d "$(pwd)/artifacts/ipa-package.XXXXXX")
trap 'rm -rf "$PACKAGE"' EXIT
mkdir -p "$PACKAGE/Payload"
cp -R "$APP" "$PACKAGE/Payload/"
(cd "$PACKAGE" && /usr/bin/zip -qry CortexAnimeNative-UNSIGNED.ipa Payload)
file "$APP/$BIN_NAME" "$WIDGET" | tee artifacts/device-binary.txt
xcrun vtool -show-build "$APP/$BIN_NAME" | tee -a artifacts/device-binary.txt
xcrun vtool -show-build "$WIDGET" | tee -a artifacts/device-binary.txt
python3 Build/verify_device_ipa.py "$PACKAGE/CortexAnimeNative-UNSIGNED.ipa" --report artifacts/ipa-verification.json
mv "$PACKAGE/CortexAnimeNative-UNSIGNED.ipa" artifacts/CortexAnimeNative-UNSIGNED.ipa
