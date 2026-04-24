# BarSalam

BarSalam is a native macOS menu bar app for daily Muslim prayer times.

The current project state implements Phases 0, 1, 2, 3, 4, and 5 from `BAR_SALAM_PLAN.md`: a buildable SwiftUI menu bar shell, utility-app packaging, initial source structure, core prayer-time domain models, next-prayer calculation, focused tests, a richer prayer-time popover, persisted basic settings, provider selection infrastructure, an AlAdhan prayer-time provider, automatic Core Location lookup, reverse-geocoded location context, manual location override, schedule caching, and a refresh coordinator.

## Requirements

- macOS 13 or later
- Swift 6 toolchain
- Full Xcode is recommended for normal app development, but the current shell can be built with the command-line Swift toolchain.

## Build

```bash
swift build
```

## Test

```bash
swift test
```

## Run During Development

```bash
swift run BarSalam
```

This starts the SwiftUI menu bar app directly from SwiftPM.

## Package As A Menu Bar App Bundle

```bash
scripts/package_app.sh
open .build/BarSalam.app
```

The generated app bundle uses `Resources/Info.plist`, including `LSUIElement = true`, so it behaves as a menu-bar utility without a Dock icon.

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
    Location/
    Notifications/
    PrayerTimes/
  Utilities/
Sources/BarSalamCore/
  Models/
  PrayerTimes/
Tests/
  BarSalamCoreTests/
```

## Current Limitations

- AlAdhan is the first real provider; official country-specific providers are future work.
- Notification scheduling is planned in a later MVP phase.
- Manual location uses city/country address lookup for providers; manual coordinate entry is future work.
- `xcodebuild` verification requires full Xcode to be selected with `xcode-select`; this environment currently has Command Line Tools active.
