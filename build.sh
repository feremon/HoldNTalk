#!/bin/bash
# Builds HoldNTalk.app into ./build. Usage: ./build.sh
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="build/HoldNTalk.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp "$(swift build -c release --show-bin-path)/HoldNTalk" "$APP/Contents/MacOS/HoldNTalk"
cp Info.plist "$APP/Contents/Info.plist"

# Ad-hoc signature so macOS can attach the mic and Accessibility permissions to the app.
codesign --force --sign - "$APP"

echo "Built $APP"
echo "Run it with: open $APP"
