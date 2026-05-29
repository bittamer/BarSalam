# BarSalam

BarSalam is a native macOS menu bar app for daily Muslim prayer times.

The current project state implements Phases 0 through 8 from `BAR_SALAM_PLAN.md`: a buildable SwiftUI menu bar shell, utility-app packaging, initial source structure, core prayer-time domain models, next-prayer calculation, focused tests, a richer prayer-time popover, persisted basic settings, provider selection infrastructure, AlAdhan plus country-specific prayer-time providers, automatic Core Location lookup, reverse-geocoded location context, manual location override, schedule caching, a refresh coordinator, local prayer reminder scheduling, launch-at-login support, lifecycle refresh after wake or day changes, integration tests, bundle verification, and a manual QA checklist.

## Requirements

- macOS 13 or later
- Swift 6 toolchain
- Full Xcode 26.5 is required for widget-extension development and verification.
- The current SwiftPM app/core targets remain macOS 13 compatible.
- The planned WidgetKit extension targets macOS 14 or later for native Desktop and Notification Center widgets, while avoiding Tahoe-only APIs unless they become necessary.

For widget work, the active developer directory must point at full Xcode and the Xcode license must be accepted:

```bash
sudo xcodebuild -license accept
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
xcodebuild -version
```

## Build

```bash
swift build
```

## Test

```bash
swift test
```

## Verify

```bash
scripts/verify.sh
```

This runs `swift build`, `swift test`, packages `.build/BarSalam.app` through Xcode, and checks app/widget bundle metadata plus signed app-group entitlements.

## Widget Signing

The Xcode app and widget targets use automatic signing with app group entitlements. Before building the widget from Xcode, register and enable this app group for both bundle identifiers in the selected Apple Developer team:

```text
group.com.hubbi.BarSalam
```

Bundle identifiers:

- `com.hubbi.BarSalam`
- `com.hubbi.BarSalam.WidgetExtension`

The project does not commit a personal `DEVELOPMENT_TEAM` value. Set the team in Xcode, or pass it when building:

```bash
xcodebuild \
  -project BarSalam.xcodeproj \
  -scheme BarSalam \
  -configuration Debug \
  DEVELOPMENT_TEAM=YOURTEAMID \
  build
```

## Run During Development

```bash
swift run BarSalam
```

This starts the SwiftUI menu bar app directly from SwiftPM.

When launched this way, macOS app-bundle-only integrations such as UserNotifications and launch at login are reported as unavailable. Use the packaged `.app` path below to exercise those features.

## Package As A Menu Bar App Bundle

```bash
scripts/package_app.sh
open .build/BarSalam.app
```

The generated app bundle is built from `BarSalam.xcodeproj` and includes `Contents/PlugIns/BarSalamWidgetExtension.appex`. It uses `Resources/Info.plist`, including `LSUIElement = true`, so it behaves as a menu-bar utility without a Dock icon.

## Project Structure

```text
Sources/BarSalam/
  App/
  Features/
    MenuBar/
    Settings/
  Models/
  Persistence/
  Services/
    Lifecycle/
    Location/
    Notifications/
    PrayerTimes/
  Utilities/
Sources/BarSalamCore/
  Models/
  Notifications/
  PrayerTimes/
Tests/
  BarSalamCoreTests/
  BarSalamTests/
```

## Prayer Sources

BarSalam automatically selects a country-specific provider when one is available, with AlAdhan as the fallback:

- Indonesia (`ID`): MyQuran API, using Indonesian city schedule data attributed in the ecosystem to Kemenag/Bimas Islam.
- Japan (`JP`): AlAdhan with the Muslim World League calculation method preset.
- Other countries: AlAdhan default provider.

## Manual QA

Use `QA_CHECKLIST.md` for manual MVP checks against a packaged app build.

## Current Limitations

- Japan currently uses the Muslim World League calculation preset through AlAdhan because a stable national official JSON API was not identified.
- Manual location uses city/country address lookup for providers; manual coordinate entry is future work.
- Launch at login uses macOS `SMAppService` and may show `Requires approval` depending on system settings and app installation context.
- Widget support is planned in `BAR_SALAM_WIDGET_IMPLEMENTATION_PLAN.md`; the current SwiftPM-only package script does not yet embed a WidgetKit extension.
