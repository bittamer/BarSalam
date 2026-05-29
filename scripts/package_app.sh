#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_PATH="$ROOT_DIR/BarSalam.xcodeproj"
SCHEME="${SCHEME:-BarSalam}"
CONFIGURATION="${CONFIGURATION:-Debug}"
DERIVED_DATA_PATH="${DERIVED_DATA_PATH:-$ROOT_DIR/.build/XcodeDerivedData}"
APP_DIR="$ROOT_DIR/.build/BarSalam.app"

case "$CONFIGURATION" in
    debug)
        CONFIGURATION="Debug"
        ;;
    release)
        CONFIGURATION="Release"
        ;;
esac

if [[ ! -d "$PROJECT_PATH" ]]; then
    echo "Missing Xcode project: $PROJECT_PATH" >&2
    exit 1
fi

if [[ -z "${DEVELOPER_DIR:-}" && -d "/Applications/Xcode.app/Contents/Developer" ]]; then
    export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
fi

if ! command -v xcodebuild >/dev/null 2>&1; then
    echo "xcodebuild is required to package BarSalam with its widget extension." >&2
    echo "Install Xcode 26.5, then run:" >&2
    echo "  sudo xcodebuild -license accept" >&2
    echo "  sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer" >&2
    exit 1
fi

XCODEBUILD_ARGS=(
    -project "$PROJECT_PATH"
    -scheme "$SCHEME"
    -configuration "$CONFIGURATION"
    -derivedDataPath "$DERIVED_DATA_PATH"
    build
)

if [[ -n "${DEVELOPMENT_TEAM:-}" ]]; then
    XCODEBUILD_ARGS+=("DEVELOPMENT_TEAM=$DEVELOPMENT_TEAM")
fi

xcodebuild "${XCODEBUILD_ARGS[@]}" "$@"

BUILT_APP_DIR="$DERIVED_DATA_PATH/Build/Products/$CONFIGURATION/BarSalam.app"
WIDGET_EXTENSION_DIR="$BUILT_APP_DIR/Contents/PlugIns/BarSalamWidgetExtension.appex"

if [[ ! -d "$BUILT_APP_DIR" ]]; then
    echo "Xcode build completed, but the app bundle was not found: $BUILT_APP_DIR" >&2
    exit 1
fi

if [[ ! -d "$WIDGET_EXTENSION_DIR" ]]; then
    echo "Xcode build completed, but the widget extension was not embedded: $WIDGET_EXTENSION_DIR" >&2
    exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$(dirname "$APP_DIR")"
ditto "$BUILT_APP_DIR" "$APP_DIR"

echo "$APP_DIR"
