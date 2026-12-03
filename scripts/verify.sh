#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/.build/BarSalam.app"
APP_INFO_PLIST="$APP_DIR/Contents/Info.plist"
APP_EXECUTABLE="$APP_DIR/Contents/MacOS/BarSalam"
WIDGET_EXTENSION_DIR="$APP_DIR/Contents/PlugIns/BarSalamWidgetExtension.appex"
APP_GROUP_SUFFIX="com.hubbi.BarSalam"

cd "$ROOT_DIR"

if [[ -z "${DEVELOPER_DIR:-}" && -d "/Applications/Xcode.app/Contents/Developer" ]]; then
    export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
fi

fail() {
    echo "Verification failed: $*" >&2
    exit 1
}

info_plist_for_bundle() {
    local bundle_dir="$1"

    if [[ -f "$bundle_dir/Contents/Info.plist" ]]; then
        echo "$bundle_dir/Contents/Info.plist"
    elif [[ -f "$bundle_dir/Info.plist" ]]; then
        echo "$bundle_dir/Info.plist"
    else
        fail "missing Info.plist in $bundle_dir"
    fi
}

extract_plist_value() {
    local key="$1"
    local plist="$2"

    plutil -extract "$key" raw -o - "$plist"
}

assert_plist_value() {
    local key="$1"
    local expected="$2"
    local plist="$3"
    local actual

    actual="$(extract_plist_value "$key" "$plist")"

    if [[ "$actual" != "$expected" ]]; then
        fail "expected $key=$expected in $plist, got $actual"
    fi
}

signed_entitlement() {
    local bundle_dir="$1"
    local key_path="$2"
    local temporary_entitlements
    local value

    temporary_entitlements="$(mktemp)"
    if ! codesign --display --entitlements :- "$bundle_dir" >"$temporary_entitlements" 2>/dev/null; then
        rm -f "$temporary_entitlements"
        fail "unable to read signed entitlements from $bundle_dir"
    fi

    value="$(plutil -extract "$key_path" raw -o - "$temporary_entitlements" 2>/dev/null || true)"
    rm -f "$temporary_entitlements"
    echo "$value"
}

signing_team_identifier() {
    local bundle_dir="$1"
    local team_identifier

    team_identifier="$(codesign --display --verbose=2 "$bundle_dir" 2>&1 | sed -n 's/^TeamIdentifier=//p')"
    if [[ "$team_identifier" == "not set" ]]; then
        team_identifier=""
    fi

    echo "$team_identifier"
}

# macOS only grants a group container to an app group prefixed with the signing team ID.
assert_entitlement_app_group() {
    local bundle_dir="$1"
    local team_identifier
    local app_group

    team_identifier="$(signing_team_identifier "$bundle_dir")"

    app_group="$(signed_entitlement "$bundle_dir" 'com\.apple\.security\.application-groups.0')"
    if [[ "$app_group" != "$team_identifier.$APP_GROUP_SUFFIX" ]]; then
        fail "expected app group $team_identifier.$APP_GROUP_SUFFIX in signed entitlements for $bundle_dir, got '$app_group'"
    fi
}

# macOS refuses to load a widget extension that is not sandboxed.
assert_entitlement_app_sandbox() {
    local bundle_dir="$1"
    local sandboxed

    sandboxed="$(signed_entitlement "$bundle_dir" 'com\.apple\.security\.app-sandbox')"
    if [[ "$sandboxed" != "true" ]]; then
        fail "expected com.apple.security.app-sandbox=true in signed entitlements for $bundle_dir"
    fi
}

swift build
swift test
if ! scripts/package_app.sh "$@" >/tmp/barsalam-package.log; then
    cat /tmp/barsalam-package.log >&2
    fail "Xcode package build failed"
fi

if [[ ! -d "$APP_DIR" ]]; then
    fail "missing packaged app: $APP_DIR"
fi

if [[ ! -x "$APP_EXECUTABLE" ]]; then
    fail "missing executable: $APP_EXECUTABLE"
fi

if [[ ! -d "$WIDGET_EXTENSION_DIR" ]]; then
    fail "missing widget extension: $WIDGET_EXTENSION_DIR"
fi

WIDGET_INFO_PLIST="$(info_plist_for_bundle "$WIDGET_EXTENSION_DIR")"

assert_plist_value LSUIElement true "$APP_INFO_PLIST"
assert_plist_value CFBundleIdentifier com.hubbi.BarSalam "$APP_INFO_PLIST"
assert_plist_value LSMinimumSystemVersion 13.0 "$APP_INFO_PLIST"
assert_plist_value NSLocationWhenInUseUsageDescription "BarSalam uses your location to show prayer times for your current area." "$APP_INFO_PLIST"
assert_plist_value NSLocationUsageDescription "BarSalam uses your location to show prayer times for your current area." "$APP_INFO_PLIST"
assert_plist_value CFBundleURLTypes.0.CFBundleURLSchemes.0 barsalam "$APP_INFO_PLIST"

assert_plist_value CFBundleIdentifier com.hubbi.BarSalam.WidgetExtension "$WIDGET_INFO_PLIST"
assert_plist_value LSMinimumSystemVersion 14.0 "$WIDGET_INFO_PLIST"
assert_plist_value NSExtension.NSExtensionPointIdentifier com.apple.widgetkit-extension "$WIDGET_INFO_PLIST"

assert_entitlement_app_sandbox "$WIDGET_EXTENSION_DIR"

if [[ -z "$(signing_team_identifier "$APP_DIR")" ]]; then
    echo "Verification passed: Swift build, tests, Xcode package, widget extension, and metadata are valid."
    echo "Not checked: app-group entitlements. This build is not signed by a development team, so the app and widget cannot share data. Set DEVELOPMENT_TEAM to check them."
    exit 0
fi

assert_entitlement_app_group "$APP_DIR"
assert_entitlement_app_group "$WIDGET_EXTENSION_DIR"

echo "Verification passed: Swift build, tests, Xcode package, widget extension, metadata, and entitlements are valid."
