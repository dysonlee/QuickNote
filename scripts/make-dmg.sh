#!/usr/bin/env bash
# Builds a universal QuickTab.app and packages it as build/QuickTab-<version>.dmg,
# with an Applications shortcut so it installs by drag and drop.
set -euo pipefail
cd "$(dirname "$0")/.."

./build.sh --universal

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
DMG="build/QuickTab-${VERSION}.dmg"
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

ditto build/QuickTab.app "$STAGING/QuickTab.app"
ln -s /Applications "$STAGING/Applications"

rm -f "$DMG"
hdiutil create -volname "QuickTab ${VERSION}" -srcfolder "$STAGING" -fs HFS+ -format UDZO -imagekey zlib-level=9 "$DMG" >/dev/null
hdiutil verify "$DMG" >/dev/null
echo "Built $DMG"
