# BarSalam

BarSalam is a native macOS menu bar app for daily Muslim prayer times, with a WidgetKit extension for the Desktop and Notification Center.

The current project state implements Phases 0 through 8 from `BAR_SALAM_PLAN.md` and Phases 0 through 11 from `BAR_SALAM_WIDGET_IMPLEMENTATION_PLAN.md`:

- Menu bar app: next-prayer title, prayer-time popover, settings, provider selection, AlAdhan plus country-specific providers, automatic Core Location lookup, manual location override, schedule caching, prayer reminders, launch at login, and refresh after wake or day changes.
- Widget: small and medium widgets that show the next prayer and today's schedule from a snapshot the app writes to the shared app-group container, with no-data, stale, error, and corrupt-data states.

## Requirements

- macOS 13 or later for the app; macOS 14 or later for the widget extension.
- Swift 6 toolchain for the SwiftPM targets.
- Full Xcode to build the app bundle with the embedded widget. The project was last built and verified with Xcode 27.2 on macOS 27.2.
- An Apple Development signing identity for widget installation (see [Signing And App Group](#signing-and-app-group)).

The active developer directory must point at full Xcode and the Xcode license must be accepted:

```bash
sudo xcodebuild -license accept
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
xcodebuild -version
```

`scripts/package_app.sh` uses `/Applications/Xcode.app/Contents/Developer` automatically when `DEVELOPER_DIR` is not set.

## Build And Test With SwiftPM

The SwiftPM package builds and tests the core, shared, and app targets. It does not build the widget extension.

```bash
swift build
swift test
```

## Run From SwiftPM

```bash
swift run BarSalam
```

This starts the menu bar app directly. App-bundle-only integrations (notifications, launch at login, the shared app-group container, and therefore the widget) are reported as unavailable in this mode. Use the Xcode build below for those features.

## Build The App And Widget With Xcode

The app bundle and its widget extension are built from `BarSalam.xcodeproj`:

```bash
DEVELOPMENT_TEAM=YOURTEAMID scripts/package_app.sh -allowProvisioningUpdates
open .build/BarSalam.app
```

`package_app.sh` runs `xcodebuild` for the `BarSalam` scheme (Debug by default; set `CONFIGURATION=Release` for a release build), passes any extra arguments to `xcodebuild`, and copies the result to `.build/BarSalam.app`. The bundle contains `Contents/PlugIns/BarSalamWidgetExtension.appex` and uses `Resources/Info.plist`, including `LSUIElement = true`, so it runs as a menu bar utility without a Dock icon.

You can also open `BarSalam.xcodeproj` in Xcode, set the team under Signing & Capabilities for both targets, and run the `BarSalam` scheme.

### First Launch

Launch the built app once after installing or rebuilding it. macOS registers the embedded widget extension when the app is launched, and the app writes the first widget snapshot after its first successful refresh. After that, BarSalam appears in the widget gallery with small and medium sizes.

## Verify

```bash
DEVELOPMENT_TEAM=YOURTEAMID scripts/verify.sh -allowProvisioningUpdates
```

This runs `swift build`, `swift test`, packages `.build/BarSalam.app` through Xcode, and checks the app and widget bundle metadata. For signed builds it also checks that both targets carry the team-prefixed app group and that the widget is sandboxed. Without `DEVELOPMENT_TEAM` the build is unsigned, and the script reports the entitlement checks as not checked.

## Signing And App Group

The app and widget share data through this app group:

```text
$(TeamIdentifierPrefix)com.hubbi.BarSalam
```

On macOS the group identifier must start with the signing team ID, so for team `ABCDE12345` the group is `ABCDE12345.com.hubbi.BarSalam` and the shared container is:

```text
~/Library/Group Containers/ABCDE12345.com.hubbi.BarSalam
```

Xcode-managed Mac development profiles already allow `<TeamID>.*` app groups, so no group needs to be registered in the developer portal. Automatic signing with `-allowProvisioningUpdates` creates the profiles for:

- `com.hubbi.BarSalam` (app, not sandboxed)
- `com.hubbi.BarSalam.WidgetExtension` (widget, sandboxed; macOS does not load unsandboxed widget extensions)

The project does not commit a `DEVELOPMENT_TEAM` value. Pass it on the command line or set it in Xcode.

Both targets read the app group identifier from their signed entitlements at runtime, so no team ID is hard-coded in the source.

Earlier builds used `group.com.hubbi.BarSalam`. The app no longer reads that container; it writes a new snapshot to the team-prefixed container on its next refresh. The old `~/Library/Group Containers/group.com.hubbi.BarSalam` folder is left in place and can be deleted manually.

## Widget QA Fixtures

`scripts/seed_widget_snapshot.swift` writes widget snapshot fixtures to the shared container for manual QA:

```bash
scripts/seed_widget_snapshot.swift normal|cached|stale|error|empty|missing|corrupt|long-location
```

It finds the single `~/Library/Group Containers/<TeamID>.com.hubbi.BarSalam` folder, so launch a signed build once first. Pass `--container PATH` or set `BAR_SALAM_WIDGET_CONTAINER` to write somewhere else. When it writes to the default container it also deletes WidgetKit's cached timelines for the BarSalam widget; remove the widget and add it again to load the seeded state. Click Refresh in BarSalam afterwards to restore real data.

## Project Structure

```text
BarSalam.xcodeproj          App and widget extension targets
Sources/BarSalam/           Menu bar app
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
Sources/BarSalamCore/       Prayer-time models, providers, next-prayer logic
Sources/BarSalamShared/     Widget snapshot model and app-group store
Sources/BarSalamWidget/     WidgetKit extension
Tests/
  BarSalamCoreTests/
  BarSalamSharedTests/
  BarSalamTests/
scripts/
  package_app.sh            Xcode build and .build/BarSalam.app packaging
  verify.sh                 Build, test, package, and bundle checks
  seed_widget_snapshot.swift
```

## Prayer Sources

BarSalam automatically selects a country-specific provider when one is available, with AlAdhan as the fallback:

- Indonesia (`ID`): MyQuran API, using Indonesian city schedule data attributed in the ecosystem to Kemenag/Bimas Islam.
- Japan (`JP`): AlAdhan with the Muslim World League calculation method preset.
- Other countries: AlAdhan default provider.

Prayer times are shown in the time zone of the schedule's location. For a manual location, the time zone comes from the provider's response. Times use the system 12-hour or 24-hour setting.

## Manual QA

Use `QA_CHECKLIST.md` for manual checks of the menu bar app and the widget against a packaged, signed build.

## Known Limits

- WidgetKit decides when the widget reloads. The app requests a reload after each refresh, and the widget timeline advances at each prayer time, but macOS may delay or batch updates.
- The widget only reads the snapshot the app saved. It does not fetch location or prayer times itself, so it shows data only after the app has run and refreshed at least once.
- Launch BarSalam once after installing or rebuilding it so macOS registers the widget extension.
- If the saved schedule is out of date, the widget shows a stale state until the app refreshes.
- The widget requires a signed build; unsigned builds cannot use the shared app-group container.
- Japan uses the Muslim World League calculation preset through AlAdhan because a stable national official JSON API was not identified.
- Manual location uses city and country lookup; manual coordinate entry is not implemented.
- Launch at login uses macOS `SMAppService` and may show `Requires approval` depending on system settings and where the app is installed.
