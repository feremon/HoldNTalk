#!/bin/bash
# Packages build/HoldNTalk.app into a drag-to-install DMG.
# Usage: ./make-dmg.sh [output.dmg]     (run ./build.sh first)
#
# If SIGN_IDENTITY is set, the DMG is signed with it as well.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/HoldNTalk.app"
DMG="${1:-build/HoldNTalk.dmg}"

if [[ ! -d "$APP" ]]; then
    echo "error: $APP not found. Run ./build.sh first." >&2
    exit 1
fi

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

# ditto keeps the code signature and extended attributes intact.
ditto "$APP" "$STAGING/HoldNTalk.app"
ln -s /Applications "$STAGING/Applications"

mkdir -p "$(dirname "$DMG")"
rm -f "$DMG"

# hdiutil sometimes fails with "Resource busy" on CI machines, so try a few times.
for attempt in 1 2 3; do
    if hdiutil create -volname HoldNTalk -srcfolder "$STAGING" -ov -format UDZO "$DMG"; then
        break
    fi
    if [[ $attempt -eq 3 ]]; then
        echo "error: hdiutil failed three times" >&2
        exit 1
    fi
    echo "hdiutil failed, retrying in 5 seconds..."
    sleep 5
done

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG"
fi

echo "Built $DMG"
