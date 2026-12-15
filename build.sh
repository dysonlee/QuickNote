#!/usr/bin/env bash
# Builds a release QuickTab.app into ./build and signs it.
# Signing with a stable local certificate keeps Accessibility / Screen Recording grants valid across rebuilds;
# an ad-hoc signature changes on every build and macOS then silently drops the grants.
#
# Usage: ./build.sh [--universal]   (--universal: one binary for Apple Silicon and Intel)
set -euo pipefail
cd "$(dirname "$0")"

APP="build/QuickTab.app"
ARCH_FLAGS=()
case "${1:-}" in
    "") ;;
    --universal) ARCH_FLAGS=(--arch arm64 --arch x86_64) ;;
    *) echo "usage: $0 [--universal]" >&2; exit 64 ;;
esac

swift build -c release ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"} --show-bin-path)/QuickTab" "$APP/Contents/MacOS/QuickTab"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
SIGNING_IDENTITY="QuickTab Local Signing"
if security find-certificate -c "$SIGNING_IDENTITY" >/dev/null 2>&1; then
    codesign --force --sign "$SIGNING_IDENTITY" --identifier local.quicktab "$APP"
else
    echo "warning: certificate '$SIGNING_IDENTITY' not found; ad-hoc signing (permissions reset on every rebuild)" >&2
    codesign --force --sign - --identifier local.quicktab "$APP"
fi

echo "Built $APP"
