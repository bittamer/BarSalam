# BarSalam Widget Implementation Plan

## 1. Purpose

BarSalam currently works as a native macOS menu bar app. This plan describes how to add a native macOS WidgetKit widget while preserving the existing menu bar experience.

The widget should make BarSalam glanceable from the macOS Desktop and Notification Center. It should show the next prayer and today's prayer times using data already prepared by the app.

This plan is written for development on macOS Tahoe 26.5 with Xcode 26.5 installed.

## 2. Target Outcome

When the work is complete:

- BarSalam continues to run as a menu bar utility.
- BarSalam also ships a native WidgetKit extension.
- The widget appears in the macOS widget gallery after the app has been launched once.
- Users can add the widget to the Desktop or Notification Center.
- The widget shows the next prayer, time remaining, location, and today's prayer schedule.
- The widget updates when the app refreshes prayer times.
- The widget works from shared cached data and does not perform location or network refreshes itself.

## 3. Product Scope

### 3.1 Initial Widget Experience

The initial widget release should support:

- Small widget:
  - app identity
  - next prayer name
  - next prayer time
  - relative time until next prayer
  - current location summary

- Medium widget:
  - app identity
  - next prayer summary
  - today's ordered prayer list
  - highlighted next prayer
  - location and source summary

- State handling:
  - no data yet
  - cached data
  - stale data
  - refresh error
  - missing location

- Widget tap behavior:
  - clicking the widget opens BarSalam
  - optional deep link opens settings or the main popover-related app action

### 3.2 Non-Goals For Initial Release

The initial release should not include:

- interactive widget controls that mutate settings
- configurable widget intents
- multiple locations in separate widget instances
- background network fetching from the widget extension
- background location access from the widget extension
- live second-by-second countdowns
- iOS, iPadOS, or watchOS widget targets
- App Store distribution work beyond the signing and entitlement structure needed for local/private builds

These can be added after the native macOS widget is stable.

## 4. Current Project State

The current repository is Swift Package Manager based:

- `Package.swift` defines:
  - `BarSalamCore` library target
  - `BarSalam` executable target
  - test targets
- `scripts/package_app.sh` manually builds a `.app` bundle.
- `Resources/Info.plist` configures the app as an `LSUIElement` menu bar utility.
- The app uses AppKit status item plumbing in `Sources/BarSalam/App/StatusItemController.swift`.
- App state and refresh logic live in `Sources/BarSalam/App/AppState.swift`.
- The schedule cache currently writes to Application Support in `Sources/BarSalam/Persistence/PrayerScheduleCache.swift`.

Important constraint:

WidgetKit widgets ship as app extensions. The current SwiftPM-only manual packaging flow is not enough for a complete native widget distribution path. The app needs an Xcode app target with an embedded Widget Extension target.

## 5. Technical Direction

### 5.1 Architecture Summary

Use a containing macOS app plus WidgetKit app extension:

```text
BarSalam.app
  Contents/
    MacOS/
      BarSalam
    PlugIns/
      BarSalamWidgetExtension.appex
```

Data flow:

```text
App refreshes prayer schedule
        |
        v
App writes normal app cache
        |
        v
App writes widget snapshot into app group container
        |
        v
App calls WidgetCenter.reloadTimelines(ofKind:)
        |
        v
Widget extension reads snapshot and renders timeline entries
```

The widget should not import the app target. It should import only widget-safe shared code.

### 5.2 Shared Data Model

Create a widget-facing snapshot model that is intentionally smaller and more stable than full app state.

Recommended fields:

- schema version
- snapshot saved date
- current schedule
- tomorrow schedule
- location display name
- source display name
- is cached
- is stale
- optional error summary

The snapshot can reuse `PrayerSchedule`, `PrayerTime`, `PrayerName`, and `LocationContext` from `BarSalamCore` because those models are already `Codable`, `Equatable`, and `Sendable`.

### 5.3 Shared Storage

Use an app group container for app and widget communication.

Recommended app group identifier:

```text
$(TeamIdentifierPrefix)com.hubbi.BarSalam
```

macOS only grants group containers whose identifier starts with the signing team ID, so the `group.` prefix used on iOS does not work here.

Recommended snapshot path inside the shared container:

```text
Library/Application Support/BarSalam/WidgetSnapshot.json
```

The app writes the file atomically. The widget reads it synchronously and quickly from the timeline provider.

### 5.4 Widget Timeline Strategy

WidgetKit extensions are not continuously running. The timeline provider should create entries at meaningful prayer-time boundaries.

Recommended timeline entries:

- now
- next prayer time
- each remaining prayer time today
- start of tomorrow
- fallback refresh after a stale interval

The app should also call:

```swift
WidgetCenter.shared.reloadTimelines(ofKind: BarSalamWidgetConstants.kind)
```

after writing a new snapshot.

Avoid minute-by-minute timeline reloads. WidgetKit update frequency is budgeted by the system, and the widget should use date-relative display where practical.

## 6. Dependencies And References

Apple documentation:

- [Creating a Widget Extension](https://developer.apple.com/documentation/WidgetKit/Creating-a-Widget-Extension)
- [Keeping a Widget Up To Date](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date)
- [Configuring App Groups](https://developer.apple.com/documentation/xcode/configuring-app-groups)
- [Accessing App Group Containers](https://developer.apple.com/documentation/xcode/accessing-app-group-containers)
- [Linking to Specific App Scenes From Your Widget or Live Activity](https://developer.apple.com/documentation/WidgetKit/Linking-to-specific-app-scenes-from-your-widget-or-Live-Activity)
- [SwiftUI `widgetURL(_:)`](https://developer.apple.com/documentation/SwiftUI/View/widgetURL%28_%3A%29)

Local project files to account for:

- `Package.swift`
- `Resources/Info.plist`
- `scripts/package_app.sh`
- `scripts/verify.sh`
- `Sources/BarSalam/App/AppState.swift`
- `Sources/BarSalam/Persistence/PrayerScheduleCache.swift`
- `Sources/BarSalamCore/PrayerTimes/NextPrayerCalculator.swift`
- `Sources/BarSalam/Features/MenuBar/MenuBarPopoverView.swift`

## 7. Implementation Phases

### Phase 0: Environment And Build Preconditions

Goal: make sure the local toolchain can build an app with an extension target.

#### Ticket WID-001: Select Xcode 26.5 Developer Directory

Priority: P0

Dependencies: none

Scope:

- Confirm Xcode 26.5 is installed.
- Switch the active developer directory from Command Line Tools to full Xcode.
- Confirm `xcodebuild` is available.

Suggested command:

```bash
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
xcodebuild -version
```

Acceptance criteria:

- `xcode-select -p` points to an Xcode developer directory.
- `xcodebuild -version` reports Xcode 26.5.
- `swift --version` still works.

Verification:

```bash
xcode-select -p
xcodebuild -version
swift --version
```

#### Ticket WID-002: Confirm Deployment Target Policy

Priority: P0

Dependencies: WID-001

Scope:

- Decide whether the app remains macOS 13+ or moves to a newer minimum.
- Decide the widget extension deployment target.
- Recommended initial policy:
  - keep the app and core package compatible with the current minimum where practical
  - set the widget extension to the lowest macOS version that supports the selected WidgetKit APIs
  - avoid Tahoe-only APIs unless they materially improve the widget

Acceptance criteria:

- Deployment target policy is recorded in the Xcode project build settings.
- README notes the widget availability requirement.

Verification:

- Inspect app and widget target build settings.
- Confirm the selected WidgetKit APIs compile at the chosen deployment target.

### Phase 1: Project Structure And Targets

Goal: add the project structure required to ship an embedded widget extension.

#### Ticket WID-003: Add Canonical Xcode Project

Priority: P0

Dependencies: WID-001, WID-002

Scope:

- Add `BarSalam.xcodeproj`.
- Configure a macOS app target named `BarSalam`.
- Configure the app target to build existing app sources.
- Keep SwiftPM as the source organization and test runner where possible.
- Ensure the app target uses `Resources/Info.plist` or an equivalent Xcode-managed Info configuration.

Acceptance criteria:

- `BarSalam.xcodeproj` exists.
- The app target builds.
- The app target uses bundle identifier `com.hubbi.BarSalam`.
- The app remains a menu bar utility with no Dock icon.

Verification:

```bash
xcodebuild -project BarSalam.xcodeproj -scheme BarSalam -configuration Debug build
```

#### Ticket WID-004: Add Widget Extension Target

Priority: P0

Dependencies: WID-003

Scope:

- Add a WidgetKit extension target named `BarSalamWidgetExtension`.
- Use bundle identifier `com.hubbi.BarSalam.WidgetExtension`.
- Embed the extension in the containing app.
- Create an initial placeholder widget that compiles.

Acceptance criteria:

- The widget extension target builds.
- The app bundle contains `Contents/PlugIns/BarSalamWidgetExtension.appex`.
- The widget uses WidgetKit, not the deprecated Notification Center Today widget API.

Verification:

```bash
xcodebuild -project BarSalam.xcodeproj -scheme BarSalam -configuration Debug build
find ~/Library/Developer/Xcode/DerivedData -name BarSalamWidgetExtension.appex -print
```

#### Ticket WID-005: Add Shared Widget-Safe Module

Priority: P0

Dependencies: WID-003, WID-004

Scope:

- Add a shared target or module for code imported by both the app and widget.
- Recommended name: `BarSalamShared`.
- Keep it free of AppKit, CoreLocation, ServiceManagement, UserNotifications, and app lifecycle dependencies.
- Make it depend on `BarSalamCore`.

Candidate files:

```text
Sources/BarSalamShared/
  Widget/
    BarSalamWidgetConstants.swift
    BarSalamWidgetSnapshot.swift
    BarSalamWidgetSnapshotStore.swift
    BarSalamWidgetTimelineBuilder.swift
```

Acceptance criteria:

- App target can import `BarSalamShared`.
- Widget extension target can import `BarSalamShared`.
- SwiftPM tests can cover the shared module.

Verification:

```bash
swift test
xcodebuild -project BarSalam.xcodeproj -scheme BarSalam -configuration Debug build
```

### Phase 2: Signing, Entitlements, And App Group

Goal: give the app and widget a legal shared storage channel.

#### Ticket WID-006: Add App Group Entitlements

Priority: P0

Dependencies: WID-003, WID-004

Scope:

- Add app group entitlement to the main app target.
- Add the same app group entitlement to the widget extension target.
- Use the shared identifier:

```text
$(TeamIdentifierPrefix)com.hubbi.BarSalam
```

Acceptance criteria:

- Both targets have the same app group entitlement.
- The app and widget can resolve the app group container URL.

Verification:

```bash
codesign --display --entitlements :- path/to/BarSalam.app
codesign --display --entitlements :- path/to/BarSalam.app/Contents/PlugIns/BarSalamWidgetExtension.appex
```

#### Ticket WID-007: Define Signing Strategy For Local Builds

Priority: P0

Dependencies: WID-006

Scope:

- Decide whether local builds use automatic signing with a development team or manual signing.
- Confirm app group registration is available for the selected Apple Developer team.
- Update build settings accordingly.

Acceptance criteria:

- Local Xcode build signs the app and extension.
- The embedded extension is accepted by macOS.
- The app launches without code signing errors.

Verification:

- Build from Xcode.
- Launch the built app.
- Confirm no code signing or extension registration errors appear in Console.

### Phase 3: Shared Snapshot Storage

Goal: create the stable data contract between app and widget.

#### Ticket WID-008: Define Widget Snapshot Model

Priority: P0

Dependencies: WID-005

Scope:

- Add `BarSalamWidgetSnapshot`.
- Include enough data for all widget states.
- Add a schema version to allow future migrations.
- Keep the model codable and deterministic.

Recommended shape:

```swift
public struct BarSalamWidgetSnapshot: Codable, Equatable, Sendable {
    public var schemaVersion: Int
    public var savedAt: Date
    public var currentSchedule: PrayerSchedule?
    public var tomorrowSchedule: PrayerSchedule?
    public var locationDisplayName: String
    public var sourceDisplayName: String
    public var isShowingCachedSchedule: Bool
    public var errorMessage: String?
}
```

Acceptance criteria:

- Snapshot compiles in a widget-safe module.
- Snapshot can represent normal, empty, stale, and error states.
- Snapshot avoids direct references to `AppState`.

Verification:

- Add unit tests for encoding and decoding.
- Add tests for empty and populated snapshots.

#### Ticket WID-009: Implement App Group Snapshot Store

Priority: P0

Dependencies: WID-006, WID-008

Scope:

- Add `BarSalamWidgetSnapshotStore`.
- Resolve app group container URL through `FileManager`.
- Use dependency injection for tests.
- Save snapshots atomically.
- Load snapshots defensively.

Store responsibilities:

- create parent directory if needed
- encode using `JSONEncoder`
- decode using `JSONDecoder`
- return empty state on missing file
- return corrupt state or nil on invalid data
- expose the file URL for diagnostics only

Acceptance criteria:

- App can save a snapshot.
- Widget can load the same snapshot.
- Missing or corrupt files do not crash.

Verification:

- Unit tests with temporary directories.
- Manual test by inspecting the shared container file.

#### Ticket WID-010: Add Snapshot Staleness Helpers

Priority: P1

Dependencies: WID-008

Scope:

- Add helper methods to classify snapshot freshness.
- Stale should mean the current schedule date is not the same local day as now.
- Expired should mean there is no usable current or tomorrow schedule.

Acceptance criteria:

- Staleness is deterministic with injected `Date` and `Calendar`.
- Time zone-sensitive behavior is tested.

Verification:

- Unit tests with Jakarta, Tokyo, and UTC calendars.

### Phase 4: App Publishing Integration

Goal: write widget data whenever app data changes.

#### Ticket WID-011: Publish Snapshot After Successful Refresh

Priority: P0

Dependencies: WID-009

Scope:

- In `AppState`, after a successful schedule refresh:
  - save the normal schedule cache
  - create a widget snapshot
  - save it to the app group snapshot store
  - request widget timeline reload

Acceptance criteria:

- A successful app refresh updates widget shared data.
- Errors writing the widget snapshot do not break app refresh.
- The menu bar UI remains unchanged.

Verification:

- Unit or integration test around snapshot creation where possible.
- Manual test by refreshing in the app and checking snapshot file modification date.

#### Ticket WID-012: Publish Snapshot After Cache Load

Priority: P0

Dependencies: WID-011

Scope:

- When `AppState` loads an existing cached schedule, publish that cached schedule to the widget store.
- Mark the snapshot as cached.
- Preserve stale messaging.

Acceptance criteria:

- The widget has data immediately after app launch if the app cache exists.
- The widget can show stale/cached state correctly.

Verification:

- Launch app offline with existing cache.
- Confirm widget snapshot exists and indicates cached data.

#### Ticket WID-013: Publish Snapshot For Temporary Mock Fallback

Priority: P1

Dependencies: WID-011

Scope:

- When the app falls back to mock data after refresh failure, decide whether to publish it to the widget.
- Recommended behavior:
  - publish mock fallback only if the app is also showing it
  - include an error summary
  - avoid making mock data look authoritative

Acceptance criteria:

- Widget state matches what the menu bar popover shows.
- Mock fallback includes visible error context.

Verification:

- Simulate provider failure.
- Confirm widget does not show mock data as fresh official data.

#### Ticket WID-014: Reload Widget Timelines From App

Priority: P0

Dependencies: WID-011

Scope:

- Add a small app-side widget reload service.
- Import WidgetKit only where needed.
- Call `WidgetCenter.shared.reloadTimelines(ofKind:)` after successful widget snapshot writes.

Acceptance criteria:

- Timeline reload requests are scoped to the BarSalam widget kind.
- Reload failures are non-fatal.
- The app does not spam reloads for every menu bar minute tick.

Verification:

- Manual app refresh triggers widget timeline update.
- Confirm no reload call happens from `startMenuBarRefreshTimer`.

### Phase 5: Timeline Generation

Goal: build predictable WidgetKit timelines from shared schedule data.

#### Ticket WID-015: Define Widget Entry Model

Priority: P0

Dependencies: WID-008

Scope:

- Add `BarSalamWidgetEntry`.
- Include:
  - entry date
  - render state
  - next prayer
  - countdown reference
  - ordered prayers
  - location
  - source
  - stale/error flags

Acceptance criteria:

- Entry conforms to `TimelineEntry`.
- Entry can represent placeholder, empty, normal, stale, and error states.

Verification:

- Compile widget target.
- Unit test entry construction from snapshots.

#### Ticket WID-016: Implement Timeline Builder

Priority: P0

Dependencies: WID-015

Scope:

- Add `BarSalamWidgetTimelineBuilder`.
- Convert a snapshot into timeline entries.
- Use `NextPrayerCalculator` for next-prayer logic.
- Schedule entries at prayer boundaries.

Cases to cover:

- before Fajr
- between prayers
- after Isha with tomorrow schedule
- after Isha without tomorrow schedule
- stale current schedule
- no schedule
- error state

Acceptance criteria:

- Timeline builder is testable without WidgetKit runtime.
- Entry dates are monotonic.
- Reload policy is sensible and not overly aggressive.

Verification:

- Unit tests with fixed fixtures.
- Validate edge cases around midnight and time zones.

#### Ticket WID-017: Implement Widget Provider

Priority: P0

Dependencies: WID-009, WID-016

Scope:

- Add `TimelineProvider`.
- Implement:
  - `placeholder(in:)`
  - `getSnapshot(in:completion:)`
  - `getTimeline(in:completion:)`
- Read from the app group snapshot store.
- Fall back to placeholder/empty state when data is missing.

Acceptance criteria:

- Provider returns quickly.
- Provider performs no network calls.
- Provider performs no location requests.
- Provider handles missing/corrupt shared data.

Verification:

- Xcode widget previews render.
- Manual widget gallery preview renders.

### Phase 6: Widget UI

Goal: implement polished, compact, widget-native SwiftUI views.

#### Ticket WID-018: Add Widget Visual System

Priority: P1

Dependencies: WID-015

Scope:

- Define reusable widget view helpers:
  - app glyph
  - prayer row
  - state label
  - next prayer block
- Use SwiftUI views supported in widgets.
- Use system colors and materials that render correctly on Desktop and Notification Center.

Acceptance criteria:

- UI supports light and dark modes.
- Text does not truncate poorly in normal data cases.
- The widget has a quiet, compact BarSalam identity.

Verification:

- Xcode previews for light and dark.
- Desktop widget manual check.

#### Ticket WID-019: Implement Small Widget

Priority: P0

Dependencies: WID-017, WID-018

Scope:

- Build `.systemSmall` layout.
- Show:
  - BarSalam identity
  - next prayer name
  - next prayer time
  - relative countdown
  - location summary

Acceptance criteria:

- The small widget is useful at a glance.
- It handles long location names.
- It handles unavailable data without blank output.

Verification:

- Preview with:
  - Jakarta
  - Tokyo
  - long city/region
  - no data
  - stale data

#### Ticket WID-020: Implement Medium Widget

Priority: P0

Dependencies: WID-017, WID-018

Scope:

- Build `.systemMedium` layout.
- Show:
  - next prayer summary
  - today's prayer list
  - next prayer highlight
  - source and location summary

Acceptance criteria:

- All six prayer rows fit.
- Highlighting is clear but restrained.
- Medium widget remains readable in accented/tinted widget rendering.

Verification:

- Preview and manual check on Desktop and Notification Center.

#### Ticket WID-021: Implement Widget State Views

Priority: P0

Dependencies: WID-019, WID-020

Scope:

- Add clear states for:
  - no data yet
  - stale data
  - cached data
  - error data
  - no upcoming prayer

Recommended copy:

- `Open BarSalam to load prayer times`
- `Showing cached times`
- `Refresh needed`
- `No upcoming prayer found`

Acceptance criteria:

- The widget never renders an empty or misleading state.
- Error copy is concise and does not expose debug internals.

Verification:

- Preview each state.
- Manual corruption test for shared snapshot file.

#### Ticket WID-022: Add Widget Previews

Priority: P1

Dependencies: WID-019, WID-020, WID-021

Scope:

- Add previews for `.systemSmall` and `.systemMedium`.
- Include multiple fixture entries.

Acceptance criteria:

- Previews compile in Xcode.
- Previews cover normal, stale, and empty states.

Verification:

- Open widget preview canvas in Xcode.
- Build previews from command line if supported.

### Phase 7: Deep Linking And App Activation

Goal: make widget clicks land somewhere useful.

#### Ticket WID-023: Add BarSalam URL Scheme

Priority: P1

Dependencies: WID-003

Scope:

- Add custom URL scheme:

```text
barsalam://
```

- Support routes:
  - `barsalam://open`
  - `barsalam://settings`
  - `barsalam://refresh`

Acceptance criteria:

- Opening `barsalam://open` activates BarSalam.
- Opening `barsalam://settings` shows settings.
- Opening `barsalam://refresh` triggers a refresh and opens/activates the app as appropriate.

Verification:

```bash
open 'barsalam://open'
open 'barsalam://settings'
open 'barsalam://refresh'
```

#### Ticket WID-024: Connect Widget URL Actions

Priority: P1

Dependencies: WID-023

Scope:

- Add `.widgetURL(URL(string: "barsalam://open"))` to the widget root.
- For medium widget, optionally add `Link` views for settings or refresh if the layout supports it cleanly.

Acceptance criteria:

- Clicking the widget opens BarSalam.
- Links do not interfere with normal widget rendering.

Verification:

- Add widget to Desktop.
- Click the widget.
- Confirm the app activates.

### Phase 8: Build And Packaging

Goal: make the distributable app include the widget extension correctly.

#### Ticket WID-025: Update Build Scripts For Xcode App Build

Priority: P0

Dependencies: WID-003, WID-004, WID-006

Scope:

- Update or replace `scripts/package_app.sh`.
- New package path should use `xcodebuild` so the embedded extension is built and copied correctly.
- Preserve a simple command for private builds.

Recommended command shape:

```bash
xcodebuild \
  -project BarSalam.xcodeproj \
  -scheme BarSalam \
  -configuration Release \
  -derivedDataPath .build/XcodeDerivedData \
  build
```

Acceptance criteria:

- A packaged app exists after running the script.
- The packaged app includes the widget extension.
- The packaged app launches.

Verification:

```bash
scripts/package_app.sh
find .build -name BarSalam.app -print
find .build -name BarSalamWidgetExtension.appex -print
```

#### Ticket WID-026: Verify Bundle And Extension Metadata

Priority: P0

Dependencies: WID-025

Scope:

- Confirm app bundle identifier.
- Confirm extension bundle identifier.
- Confirm extension point identifier.
- Confirm app contains extension under `Contents/PlugIns`.
- Confirm minimum system versions.

Acceptance criteria:

- App metadata is correct.
- Widget extension metadata is correct.
- `pluginkit` can see the extension after app launch if applicable.

Verification:

```bash
plutil -p path/to/BarSalam.app/Contents/Info.plist
plutil -p path/to/BarSalam.app/Contents/PlugIns/BarSalamWidgetExtension.appex/Contents/Info.plist
```

#### Ticket WID-027: Update Verification Script

Priority: P1

Dependencies: WID-025, WID-026

Scope:

- Update `scripts/verify.sh` to check:
  - Swift tests
  - Xcode build
  - app bundle exists
  - widget extension exists
  - app and extension bundle IDs
  - entitlements contain app group

Acceptance criteria:

- `scripts/verify.sh` is the single local verification command.
- Failure messages point to the failing requirement.

Verification:

```bash
scripts/verify.sh
```

### Phase 9: Automated Tests

Goal: prove the shared data and timeline behavior before manual QA.

#### Ticket WID-028: Add Shared Snapshot Tests

Priority: P0

Dependencies: WID-008

Scope:

- Test encoding and decoding.
- Test backwards-compatible schema behavior where practical.
- Test missing optional data.

Acceptance criteria:

- Snapshot tests pass with `swift test`.
- Snapshot format is deterministic enough for debugging.

Verification:

```bash
swift test --filter BarSalamSharedTests
```

#### Ticket WID-029: Add Snapshot Store Tests

Priority: P0

Dependencies: WID-009

Scope:

- Test save.
- Test load.
- Test missing file.
- Test corrupt file.
- Test directory creation.
- Test atomic overwrite behavior as much as practical.

Acceptance criteria:

- Store tests use temporary directories.
- Tests do not require real app group entitlements.

Verification:

```bash
swift test --filter BarSalamWidgetSnapshotStoreTests
```

#### Ticket WID-030: Add Timeline Builder Tests

Priority: P0

Dependencies: WID-016

Scope:

- Test timeline entries for:
  - before Fajr
  - between Fajr and Sunrise
  - between each prayer
  - after Isha
  - tomorrow schedule fallback
  - stale schedule
  - no schedule

Acceptance criteria:

- Timeline entries are deterministic.
- Entry dates are sorted.
- The next prayer matches `NextPrayerCalculator` expectations.

Verification:

```bash
swift test --filter BarSalamWidgetTimelineBuilderTests
```

#### Ticket WID-031: Add App Snapshot Publishing Tests

Priority: P1

Dependencies: WID-011, WID-012

Scope:

- Test app-side conversion from `AppState` schedule data to widget snapshot.
- Prefer extracting snapshot creation into a pure helper to avoid testing the full app lifecycle.

Acceptance criteria:

- Successful refresh state produces a normal snapshot.
- Cached state produces a cached snapshot.
- Error state includes concise error message.

Verification:

```bash
swift test
```

### Phase 10: Manual QA

Goal: verify the feature in real macOS widget surfaces.

#### Ticket WID-032: Widget Installation QA

Priority: P0

Dependencies: WID-025

Scope:

- Build and launch BarSalam.
- Confirm the widget appears in the widget gallery after first launch.
- Add small widget to Desktop.
- Add medium widget to Notification Center.

Acceptance criteria:

- Widget appears under BarSalam.
- Small and medium sizes are available.
- Widgets render without blank content.

Verification:

- Manual QA on macOS Tahoe 26.5.

#### Ticket WID-033: Widget Data Refresh QA

Priority: P0

Dependencies: WID-014, WID-032

Scope:

- Refresh prayer times from the app.
- Confirm widget updates.
- Change location mode/source settings.
- Confirm widget reflects new data after refresh.

Acceptance criteria:

- Widget shows updated location/source/prayer times.
- Menu bar title and popover still update normally.

Verification:

- Manual QA with at least one automatic location and one manual location.

#### Ticket WID-034: Widget State QA

Priority: P1

Dependencies: WID-021, WID-032

Scope:

- Test no-data state before first successful refresh.
- Test stale cache by using old cached data.
- Test provider failure.
- Test corrupt snapshot file.

Acceptance criteria:

- All states render intentionally.
- No state presents stale/mock/error data as fresh official data.

Verification:

- Manual QA plus targeted test fixtures.

#### Ticket WID-035: Visual QA

Priority: P1

Dependencies: WID-019, WID-020

Scope:

- Check Desktop and Notification Center rendering.
- Check light mode.
- Check dark mode.
- Check tinted/accented widget rendering if available.
- Check long location names.
- Check 12-hour and 24-hour system settings if supported by app formatting.

Acceptance criteria:

- Text fits within widget bounds.
- No overlapping content.
- The next prayer remains visually obvious.
- The widget feels consistent with BarSalam's quiet utility style.

Verification:

- Screenshots attached to QA notes if useful.

### Phase 11: Documentation And Release Readiness

Goal: document the new build path and widget behavior.

#### Ticket WID-036: Update README

Priority: P1

Dependencies: WID-025

Scope:

- Explain the Xcode build path.
- Explain that the widget appears after launching the app once.
- Explain app group/signing requirements.
- Keep SwiftPM commands for tests where still valid.

Acceptance criteria:

- README can onboard a developer to build the app and widget.
- README does not imply the old manual package script is sufficient if it no longer is.

Verification:

- Follow README from a clean checkout.

#### Ticket WID-037: Update QA Checklist

Priority: P1

Dependencies: WID-032, WID-033, WID-034

Scope:

- Add widget gallery checks.
- Add Desktop and Notification Center checks.
- Add stale/error/no-data checks.
- Add signing/app group checks.

Acceptance criteria:

- QA checklist covers both menu bar and widget behavior.

Verification:

- Complete QA checklist on a release candidate build.

#### Ticket WID-038: Add Known Limits Section

Priority: P2

Dependencies: WID-036

Scope:

- Document that WidgetKit controls update frequency.
- Document that the widget reads cached app data.
- Document that users should launch BarSalam once after install.
- Document that the widget does not fetch location or prayer times on its own.

Acceptance criteria:

- Users and developers have realistic expectations about update timing.

Verification:

- Known limits appear in README or QA documentation.

## 8. Milestones

### Milestone 1: Build Foundation

Includes:

- WID-001
- WID-002
- WID-003
- WID-004
- WID-005
- WID-006
- WID-007

Exit criteria:

- Xcode project builds the app and placeholder widget.
- App and extension have matching app group entitlements.

### Milestone 2: Data Contract

Includes:

- WID-008
- WID-009
- WID-010
- WID-011
- WID-012
- WID-014
- WID-028
- WID-029

Exit criteria:

- App writes widget snapshots.
- Widget-safe shared tests pass.
- Timeline reload is requested after app data changes.

### Milestone 3: Functional Widget

Includes:

- WID-015
- WID-016
- WID-017
- WID-018
- WID-019
- WID-020
- WID-021
- WID-030

Exit criteria:

- Small and medium widgets render real data from shared snapshots.
- Timeline behavior is tested.

### Milestone 4: App Integration Polish

Includes:

- WID-013
- WID-022
- WID-023
- WID-024
- WID-031

Exit criteria:

- Widget state matches app state.
- Widget clicks open BarSalam.
- Xcode previews cover major states.

### Milestone 5: Release Candidate

Includes:

- WID-025
- WID-026
- WID-027
- WID-032
- WID-033
- WID-034
- WID-035
- WID-036
- WID-037
- WID-038

Exit criteria:

- Packaged app includes widget extension.
- Verification script passes.
- Manual QA passes on macOS Tahoe 26.5.
- Documentation reflects the new build and widget behavior.

## 9. Suggested File Layout

```text
BarSalam.xcodeproj

Sources/
  BarSalam/
    App/
      AppState.swift
      WidgetReloadService.swift
      BarSalamURLHandler.swift
    Persistence/
      PrayerScheduleCache.swift

  BarSalamCore/
    Models/
    PrayerTimes/
    Notifications/

  BarSalamShared/
    Widget/
      BarSalamWidgetConstants.swift
      BarSalamWidgetSnapshot.swift
      BarSalamWidgetSnapshotFactory.swift
      BarSalamWidgetSnapshotStore.swift
      BarSalamWidgetTimelineBuilder.swift

  BarSalamWidget/
    BarSalamWidgetBundle.swift
    BarSalamWidget.swift
    BarSalamWidgetProvider.swift
    BarSalamWidgetEntry.swift
    Views/
      BarSalamWidgetView.swift
      SmallPrayerWidgetView.swift
      MediumPrayerWidgetView.swift
      WidgetStateViews.swift

Tests/
  BarSalamSharedTests/
    BarSalamWidgetSnapshotTests.swift
    BarSalamWidgetSnapshotStoreTests.swift
    BarSalamWidgetTimelineBuilderTests.swift
```

## 10. Risk Register

### Risk 1: Xcode Project Drift From SwiftPM Package

Impact: app builds differently from command-line tests.

Mitigation:

- Keep source ownership in `Sources/`.
- Keep core logic in SwiftPM targets.
- Make `scripts/verify.sh` run both SwiftPM tests and Xcode build.

### Risk 2: App Group Signing Blocks Local Builds

Impact: widget cannot read shared data or extension does not register.

Mitigation:

- Configure app group early.
- Verify entitlements before UI work is considered complete.
- Document required Apple Developer team setup.

### Risk 3: Widget Update Expectations Are Too High

Impact: user expects live minute-by-minute updates and sees delayed refreshes.

Mitigation:

- Use WidgetKit timelines for prayer boundaries.
- Call reload only when data changes.
- Use date-relative text where possible.
- Document WidgetKit update limits.

### Risk 4: Widget Shows Stale Or Mock Data As Fresh

Impact: religiously sensitive prayer times appear authoritative when they are not.

Mitigation:

- Preserve stale/cache/error metadata in snapshots.
- Add explicit stale/error widget states.
- Test failure and fallback paths.

### Risk 5: Widget Imports App-Only APIs

Impact: extension build fails or runtime behavior is unreliable.

Mitigation:

- Create `BarSalamShared`.
- Keep widget code pure SwiftUI, Foundation, WidgetKit, and BarSalamCore.
- Do not import AppKit or app target code in the widget.

## 11. Open Decisions

1. Exact widget deployment target:
   - Recommended: choose the lowest target that supports the selected WidgetKit APIs, unless Tahoe-specific APIs are needed.

2. Signing model:
   - Automatic signing is simplest for local development.
   - Manual signing may be needed for private distribution.

3. Whether the medium widget should include actions:
   - Initial recommendation: make the full widget open BarSalam.
   - Add settings/refresh links only if they do not clutter the widget.

4. Whether mock fallback should appear in the widget:
   - Initial recommendation: yes only if the app itself is showing mock fallback, with explicit error context.

5. Whether to keep `scripts/package_app.sh` name:
   - Initial recommendation: keep the script name, change implementation to Xcode build, and document the behavior change.

## 12. Definition Of Done

The widget feature is done when:

- `xcodebuild` builds the app and widget extension.
- The app launches as a menu bar utility.
- The app bundle embeds `BarSalamWidgetExtension.appex`.
- App and widget share the same app group entitlement.
- The app writes widget snapshots after refresh and cache load.
- The widget renders small and medium families from shared snapshots.
- The widget handles no-data, stale, cached, and error states.
- Clicking the widget opens BarSalam.
- Swift tests pass.
- Xcode build verification passes.
- Manual QA passes on macOS Tahoe 26.5.
- README and QA checklist explain the widget build, install, and behavior.
