#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/.build/BarSalam.app"
INFO_PLIST="$APP_DIR/Contents/Info.plist"
EXECUTABLE="$APP_DIR/Contents/MacOS/BarSalam"

cd "$ROOT_DIR"

swift build
swift test
scripts/package_app.sh >/dev/null

if [[ ! -x "$EXECUTABLE" ]]; then
    echo "Missing executable: $EXECUTABLE" >&2
    exit 1
fi

if [[ "$(plutil -extract LSUIElement raw -o - "$INFO_PLIST")" != "true" ]]; then
    echo "Expected LSUIElement=true in $INFO_PLIST" >&2
    exit 1
fi

if [[ "$(plutil -extract CFBundleIdentifier raw -o - "$INFO_PLIST")" != "com.hubbi.BarSalam" ]]; then
    echo "Unexpected bundle identifier in $INFO_PLIST" >&2
    exit 1
fi

if [[ "$(plutil -extract LSMinimumSystemVersion raw -o - "$INFO_PLIST")" != "13.0" ]]; then
    echo "Unexpected minimum macOS version in $INFO_PLIST" >&2
    exit 1
fi

plutil -extract NSLocationWhenInUseUsageDescription raw -o - "$INFO_PLIST" >/dev/null
plutil -extract NSLocationUsageDescription raw -o - "$INFO_PLIST" >/dev/null

echo "Verification passed: build, tests, package, and bundle metadata are valid."
