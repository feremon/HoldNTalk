#!/bin/bash
# Builds HoldNTalk.app into ./build. Usage: ./build.sh
#
# Optional environment variables (used by the release workflow):
#   VERSION        Sets CFBundleShortVersionString, e.g. 1.2.0
#   BUILD_NUMBER   Sets CFBundleVersion, e.g. 42
#   SIGN_IDENTITY  Signs with this certificate and the hardened runtime,
#                  e.g. "Developer ID Application: Jane Doe (TEAMID)".
#                  Without it the app gets an ad-hoc signature.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="build/HoldNTalk.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp "$(swift build -c release --show-bin-path)/HoldNTalk" "$APP/Contents/MacOS/HoldNTalk"
cp Info.plist "$APP/Contents/Info.plist"

if [[ -n "${VERSION:-}" ]]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
fi
if [[ -n "${BUILD_NUMBER:-}" ]]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$APP/Contents/Info.plist"
fi

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    # Developer ID signature with the hardened runtime, as notarization requires.
    # The entitlements file keeps microphone access working under the hardened runtime.
    codesign --force --options runtime --timestamp \
        --entitlements Resources/HoldNTalk.entitlements \
        --sign "$SIGN_IDENTITY" "$APP"
    codesign --verify --strict --verbose=2 "$APP"
else
    # Ad-hoc signature so macOS can attach the mic and Accessibility permissions to the app.
    codesign --force --sign - "$APP"
fi

echo "Built $APP"
echo "Run it with: open $APP"
