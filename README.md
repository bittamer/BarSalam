# BarSalam

BarSalam is a native macOS menu bar app for daily Muslim prayer times.

The current project state implements Phase 0 from `BAR_SALAM_PLAN.md`: a buildable SwiftUI menu bar shell, utility-app packaging, and the initial source structure.

## Requirements

- macOS 13 or later
- Swift 6 toolchain
- Full Xcode is recommended for normal app development, but the current shell can be built with the command-line Swift toolchain.

## Build

```bash
swift build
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
```

## Current Limitations

- Prayer times are mocked.
- Location, providers, notifications, and persistence are planned in later MVP phases.
- `xcodebuild` verification requires full Xcode to be selected with `xcode-select`; this environment currently has Command Line Tools active.
