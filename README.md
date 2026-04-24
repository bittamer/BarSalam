# BarSalam

BarSalam is a native macOS menu bar app for daily Muslim prayer times.

The current project state implements Phases 0, 1, 2, and 3 from `BAR_SALAM_PLAN.md`: a buildable SwiftUI menu bar shell, utility-app packaging, initial source structure, core prayer-time domain models, next-prayer calculation, focused tests, a richer prayer-time popover, persisted basic settings, provider selection infrastructure, and an AlAdhan prayer-time provider.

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

- Automatic location still uses the development Jakarta fixture until Phase 4.
- AlAdhan is the first real provider; official country-specific providers are future work.
- Notification scheduling and schedule caching are planned in later MVP phases.
- `xcodebuild` verification requires full Xcode to be selected with `xcode-select`; this environment currently has Command Line Tools active.
