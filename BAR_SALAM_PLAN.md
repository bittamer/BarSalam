# BarSalam Product And MVP Implementation Plan

## 1. Product Concept

BarSalam is a native macOS menu bar app that shows Muslim prayer times for the current day. It adapts to the user's current location, uses credible prayer-time sources appropriate to the user's country, and sends local notifications before and at selected prayer times.

The app should feel quiet, trustworthy, and fast. Its primary job is to answer four questions clearly:

- Where am I?
- What is the next prayer?
- Where did these prayer times come from?
- Will I be reminded at the right time?

## 2. Target User Experience

### 2.1 Menu Bar Presence

The app lives in the macOS menu bar.

Recommended display modes:

- Icon only.
- Next prayer name and time, for example `Maghrib 18:04`.
- Countdown, for example `Asr in 42m`.

The menu bar label should remain compact and readable. Users should be able to choose icon-only mode if they prefer a minimal menu bar.

### 2.2 Popover

Clicking the menu bar item opens a compact popover with:

- Current location.
- Current date.
- Prayer-time source.
- Last updated time.
- Today's prayer times:
  - Fajr
  - Sunrise
  - Dhuhr
  - Asr
  - Maghrib
  - Isha
- Highlighted next prayer.
- Time remaining to the next prayer.
- Manual refresh action.
- Settings action.

The popover should not feel like a dashboard. It should be glanceable.

### 2.3 Settings

Settings should include:

- Location:
  - automatic location
  - manual location override
- Source:
  - automatic source selection by country
  - manual source override
- Notifications:
  - enable/disable all notifications
  - enable/disable each prayer
  - before-prayer reminder offsets, such as 5, 10, 15, or 30 minutes
  - at-time reminders
  - sound on/off
- Display:
  - icon only
  - next prayer time
  - next prayer countdown
  - 12-hour or 24-hour clock
- Startup:
  - launch at login

## 3. Platform And Technical Direction

### 3.1 Recommended Stack

- Language: Swift
- UI: SwiftUI
- macOS app type: menu bar utility app
- Menu bar: `MenuBarExtra`
- Location: Core Location
- Notifications: UserNotifications
- Persistence: `UserDefaults` for MVP settings, with a lightweight file cache for schedules

Relevant Apple documentation:

- [MenuBarExtra](https://developer.apple.com/documentation/SwiftUI/MenuBarExtra)
- [Core Location](https://developer.apple.com/documentation/corelocation)
- [User Notifications](https://developer.apple.com/documentation/usernotifications)

### 3.2 macOS Target

Recommended MVP target:

- macOS 13 or later

Rationale:

- `MenuBarExtra` gives a clean native SwiftUI path.
- The MVP can avoid AppKit-heavy status item plumbing.
- The app can later use AppKit selectively if more control is needed.

### 3.3 App Identity

The app should behave as a menu bar utility:

- No Dock icon by default.
- No persistent main window by default.
- Settings window opens only when requested.

Use `LSUIElement = true` in the app's `Info.plist` when packaging as a menu-bar-only app.

## 4. Prayer-Time Source Strategy

Prayer times are religiously sensitive data. The app should not treat all sources as equivalent.

Preferred source order:

1. Official religious or government authority for the user's country.
2. Trusted national Islamic council or mosque federation.
3. Credible API using the country's accepted calculation method.
4. Local calculation fallback when offline or when no country-specific provider is available.

### 4.1 Country Examples

Potential sources and references:

- Malaysia:
  - Official basis: JAKIM / e-Solat.
  - Public API candidates include JAKIM-derived services such as [Waktu Solat API](https://api.waktusolat.app/), but licensing and stability should be checked before production use.
- Singapore:
  - Official basis: MUIS, [muis.gov.sg](https://www.muis.gov.sg/).
- Indonesia:
  - Official basis: Kementerian Agama / Bimas Islam, where stable data access is available.
- Global fallback:
  - [AlAdhan](https://aladhan.com/calculation-methods), using the most appropriate calculation method for the user's country.

### 4.2 Provider Architecture

The app should normalize every source into the same internal model.

```swift
protocol PrayerTimeProvider {
    var id: String { get }
    var displayName: String { get }
    var supportedCountries: [String] { get }

    func schedule(
        for date: Date,
        location: LocationContext
    ) async throws -> PrayerSchedule
}
```

Suggested providers:

- `AlAdhanProvider`
- `MUISProvider`
- `JAKIMProvider`
- `KemenagProvider`
- `LocalCalculationProvider`

MVP should start with `AlAdhanProvider` plus a provider registry that can grow into official country-specific providers.

### 4.3 Source Selection

Source selection should follow:

```text
Location -> Country/Region Resolver -> Source Selector -> PrayerTimeProvider -> Normalized PrayerSchedule
```

The source selector should support:

- automatic mode
- manual provider override
- fallback when a provider fails
- visible source attribution in the UI

## 5. Location Strategy

### 5.1 Automatic Location

On first launch:

1. Explain why the app needs location.
2. Request macOS location permission.
3. Fetch current coordinates.
4. Resolve coordinates to:
   - country code
   - city
   - administrative region
   - timezone
5. Fetch prayer times.

### 5.2 Manual Location

Manual override is essential because:

- macOS location can be approximate.
- Users may want times for another city.
- Some prayer-time systems use zones rather than exact coordinates.
- Network/VPN conditions can affect inferred location.

MVP manual location can be simple:

- city/country text input
- coordinates optional
- source provider uses address or coordinates depending on API support

### 5.3 Refresh Triggers

The app should refresh prayer times:

- on app launch
- when the user manually refreshes
- after midnight
- when location changes significantly
- when source settings change
- when notification settings change
- when the Mac wakes from sleep, if today's schedule may be stale

## 6. Notification Strategy

Use local notifications through UserNotifications. Push notifications are not needed for MVP.

### 6.1 Notification Types

Supported notification events:

- before prayer:
  - `10 minutes to Maghrib`
  - `15 minutes to Fajr`
- at prayer time:
  - `Time for Maghrib`
  - `Time for Isha`

Optional future events:

- Imsak reminder
- Jumu'ah reminder
- Ramadan-specific reminders

### 6.2 Scheduling Approach

The app should:

1. Fetch today's and tomorrow's schedules.
2. Remove pending BarSalam notification requests.
3. Schedule only enabled notification events.
4. Use stable notification identifiers.
5. Reschedule when schedules or settings change.

Example identifiers:

```text
prayer.maghrib.2026-04-24.minus-10
prayer.maghrib.2026-04-24.at-time
```

Do not schedule too far ahead. A rolling 1-3 day notification window is safer because location, timezone, daylight saving, and source data can change.

### 6.3 Notification Edge Cases

The app should handle:

- notification permission denied
- Focus mode suppressing notifications
- missed notifications after sleep
- prayer time already passed
- source refresh changing times after notifications were scheduled

## 7. Data Model

Suggested MVP models:

```swift
enum PrayerName: String, CaseIterable, Codable {
    case fajr
    case sunrise
    case dhuhr
    case asr
    case maghrib
    case isha
}

struct LocationContext: Codable, Equatable {
    var latitude: Double?
    var longitude: Double?
    var city: String?
    var region: String?
    var countryCode: String?
    var timezoneIdentifier: String
    var isManual: Bool
}

struct PrayerTime: Codable, Equatable {
    var name: PrayerName
    var date: Date
    var displayName: String
}

struct PrayerSchedule: Codable, Equatable {
    var date: Date
    var location: LocationContext
    var sourceID: String
    var sourceDisplayName: String
    var fetchedAt: Date
    var prayers: [PrayerTime]
}

struct NotificationPreference: Codable, Equatable {
    var prayerName: PrayerName
    var notifyAtTime: Bool
    var beforeOffsetsMinutes: Set<Int>
}
```

## 8. MVP Definition

The MVP should prove:

- The app can live in the menu bar.
- The app can fetch prayer times for the current day.
- The app can adapt to current or manually provided location.
- The app can show the next prayer clearly.
- The app can schedule local notifications.
- The app can attribute the prayer-time source.

### 8.1 MVP Included

- Native macOS menu bar app.
- Popover with today's prayer times.
- Automatic location permission and current-location fetch.
- Manual location fallback.
- AlAdhan provider as the first working provider.
- Source selection infrastructure, even if only one provider is fully implemented.
- Local notification permission flow.
- Notification scheduling for before-time and at-time reminders.
- Basic settings.
- Lightweight schedule cache.
- Launch at login.

### 8.2 MVP Excluded

- Full official source coverage for every country.
- App Store release polish.
- Calendar export.
- Widgets.
- iCloud sync.
- Qibla direction.
- Quran/hadith content.
- Athan audio playback.
- Advanced high-latitude rules beyond provider support.

## 9. Phase-Based MVP Implementation Plan

The plan below assumes a simple ticketing system with:

- Epic: large product area.
- Ticket: discrete implementation unit.
- Acceptance Criteria: how to know the ticket is done.
- Priority:
  - P0: required for MVP
  - P1: important but can slip if needed
  - P2: polish/follow-up

## Phase 0: Project Foundation

Goal: create a working macOS SwiftUI project with enough structure to support feature work.

### Ticket MVP-001: Create macOS App Project

Priority: P0

Description:

Create a new SwiftUI macOS app project named `BarSalam`.

Acceptance Criteria:

- Project builds locally.
- App launches on macOS.
- Bundle identifier is set.
- Minimum deployment target is macOS 13 or later.
- Repository contains a basic README with local build instructions.

### Ticket MVP-002: Configure Menu Bar Utility Mode

Priority: P0

Description:

Configure the app to appear as a menu bar utility.

Acceptance Criteria:

- App displays a menu bar item.
- App does not require a main window to function.
- Dock visibility behavior is decided and documented.
- `LSUIElement` configuration is added if using menu-bar-only mode.

### Ticket MVP-003: Establish App Folder Structure

Priority: P0

Description:

Create initial source organization.

Suggested folders:

- `App`
- `Features/MenuBar`
- `Features/Settings`
- `Services/Location`
- `Services/PrayerTimes`
- `Services/Notifications`
- `Models`
- `Persistence`
- `Utilities`

Acceptance Criteria:

- Project has clear separation between UI, services, and models.
- No feature code lives directly in the app entry point unless necessary.

## Phase 1: Core Domain Model And State

Goal: define the internal language of the app before integrating external services.

### Ticket MVP-004: Add Prayer Domain Models

Priority: P0

Description:

Implement `PrayerName`, `PrayerTime`, `PrayerSchedule`, and related data models.

Acceptance Criteria:

- Models are `Codable` where needed.
- Models can represent today's six core prayer entries.
- Unit tests cover ordering and next-prayer calculation inputs.

### Ticket MVP-005: Implement Next Prayer Calculation

Priority: P0

Description:

Given a `PrayerSchedule` and current time, determine:

- next prayer
- previous prayer
- whether all prayers for the day have passed
- countdown text

Acceptance Criteria:

- Before Fajr returns Fajr as next prayer.
- Between prayers returns the next prayer.
- After Isha returns tomorrow's Fajr when tomorrow's schedule is available.
- Sunrise is displayed but not treated as an obligatory prayer notification by default.

### Ticket MVP-006: Create App State Store

Priority: P0

Description:

Create an observable app state object that coordinates:

- current location context
- current schedule
- tomorrow schedule
- loading state
- error state
- settings

Acceptance Criteria:

- Menu bar UI can bind to app state.
- Refresh operation can update schedule and errors.
- State mutations happen on the main actor where appropriate.

## Phase 2: Menu Bar And Popover UI

Goal: make the app useful with mocked data before network/location complexity.

### Ticket MVP-007: Implement Menu Bar Label

Priority: P0

Description:

Display the app in the menu bar with a label derived from current state.

Acceptance Criteria:

- Icon-only mode works.
- Next-prayer-time mode works.
- Countdown mode works.
- Loading and error states have sensible compact labels.

### Ticket MVP-008: Implement Prayer Times Popover

Priority: P0

Description:

Build the popover shown after clicking the menu bar item.

Acceptance Criteria:

- Shows today's prayer times.
- Highlights next prayer.
- Shows location.
- Shows source.
- Shows last updated time.
- Includes refresh and settings actions.
- Handles loading and error states.

### Ticket MVP-009: Add Basic Settings Window

Priority: P0

Description:

Create a settings window with sections for location, source, notifications, and display.

Acceptance Criteria:

- Settings can be opened from the popover.
- Settings are persisted.
- Display mode setting affects the menu bar label.
- Notification toggles can be changed, even before scheduling is implemented.

## Phase 3: Prayer-Time Provider Infrastructure

Goal: fetch real prayer-time data through a provider abstraction.

### Ticket MVP-010: Define PrayerTimeProvider Protocol

Priority: P0

Description:

Add a provider protocol and common provider errors.

Acceptance Criteria:

- Providers expose ID, display name, supported countries, and fetch method.
- Provider errors distinguish network, parsing, unsupported location, and invalid response failures.

### Ticket MVP-011: Implement Provider Registry And Source Selector

Priority: P0

Description:

Create a registry that chooses a provider based on settings and location.

Acceptance Criteria:

- Automatic provider mode works.
- Manual provider override works.
- Fallback provider can be selected if country-specific provider is unavailable.
- Current source is visible in app state.

### Ticket MVP-012: Implement AlAdhan Provider

Priority: P0

Description:

Fetch prayer times from AlAdhan for coordinates or address.

Acceptance Criteria:

- Provider fetches today's schedule.
- Provider fetches tomorrow's schedule.
- Response is parsed into `PrayerSchedule`.
- Timezone and date handling are correct for the returned location.
- Source attribution says `AlAdhan` plus calculation method where available.

### Ticket MVP-013: Add Provider Response Tests

Priority: P1

Description:

Add fixture-based tests for provider parsing.

Acceptance Criteria:

- Sample successful response parses correctly.
- Missing fields produce a controlled error.
- Prayer order is stable.

## Phase 4: Location

Goal: support automatic and manual location.

### Ticket MVP-014: Implement Location Permission Flow

Priority: P0

Description:

Use Core Location to request permission and obtain the user's current coordinates.

Acceptance Criteria:

- App requests permission only when needed.
- Denied permission produces a clear UI state.
- Successful permission returns coordinates.
- Location usage description is present in `Info.plist`.

### Ticket MVP-015: Resolve Location Context

Priority: P0

Description:

Convert location data into a usable `LocationContext`.

Acceptance Criteria:

- Coordinates are stored.
- Timezone is determined.
- Country code and city are resolved where possible.
- Failure to reverse geocode does not prevent coordinate-based prayer lookup.

### Ticket MVP-016: Implement Manual Location Override

Priority: P0

Description:

Allow the user to enter a manual city/country or coordinates.

Acceptance Criteria:

- User can switch from automatic to manual location.
- Manual location persists.
- Refresh uses manual location when enabled.
- UI clearly indicates manual mode.

## Phase 5: Persistence And Refreshing

Goal: make the app reliable across launches and network interruptions.

### Ticket MVP-017: Persist User Settings

Priority: P0

Description:

Store user settings using `UserDefaults` or `AppStorage`.

Acceptance Criteria:

- Display mode persists.
- Notification preferences persist.
- Manual location persists.
- Source preference persists.

### Ticket MVP-018: Cache Prayer Schedules

Priority: P0

Description:

Cache today's and tomorrow's schedules.

Acceptance Criteria:

- App can show last successful schedule after relaunch.
- Cache includes source, location, date, and fetched time.
- Stale cache is visually indicated.
- Cache is replaced after successful refresh.

### Ticket MVP-019: Implement Refresh Coordinator

Priority: P0

Description:

Create a service that coordinates location, provider selection, fetching, caching, and state updates.

Acceptance Criteria:

- Refresh works from app launch.
- Refresh works from manual button.
- Refresh handles provider failure without losing existing cached data.
- Refresh triggers notification rescheduling after successful schedule updates.

## Phase 6: Notifications

Goal: deliver accurate local prayer reminders.

### Ticket MVP-020: Request Notification Permission

Priority: P0

Description:

Ask the user for local notification permission when they enable reminders.

Acceptance Criteria:

- App requests permission at the right time.
- Denied permission is reflected in settings.
- Settings provides guidance to enable notifications in macOS settings.

### Ticket MVP-021: Implement Notification Preferences

Priority: P0

Description:

Let users configure at-time and before-time reminders.

Acceptance Criteria:

- Per-prayer toggles work.
- Before offsets can be selected.
- Sunrise notifications are off by default.
- Preferences persist.

### Ticket MVP-022: Schedule Local Notifications

Priority: P0

Description:

Schedule local notifications for today and tomorrow based on current schedules and settings.

Acceptance Criteria:

- Existing BarSalam pending notifications are cleared before rescheduling.
- At-time reminders are scheduled.
- Before-time reminders are scheduled.
- Past notification times are skipped.
- Stable notification IDs are used.

### Ticket MVP-023: Notification Rescheduling Triggers

Priority: P0

Description:

Reschedule notifications when relevant data changes.

Acceptance Criteria:

- Reschedules after successful prayer-time refresh.
- Reschedules after notification setting changes.
- Reschedules after location/source changes.
- Reschedules on app launch using cached schedule if appropriate.

## Phase 7: App Lifecycle

Goal: make BarSalam behave well as a daily utility.

### Ticket MVP-024: Launch At Login

Priority: P1

Description:

Add a setting to launch BarSalam at login.

Acceptance Criteria:

- User can enable/disable launch at login.
- Setting persists.
- Behavior works after restarting the Mac or logging back in.

### Ticket MVP-025: Refresh On Wake And Day Change

Priority: P1

Description:

Refresh data when the Mac wakes or when the date changes.

Acceptance Criteria:

- App detects day changes while running.
- App refreshes after wake if data may be stale.
- Notifications are rescheduled after refresh.

### Ticket MVP-026: Offline And Failure States

Priority: P0

Description:

Handle network and provider errors gracefully.

Acceptance Criteria:

- Cached data remains visible after refresh failure.
- UI shows a concise error.
- User can retry.
- Error state does not duplicate notifications.

## Phase 8: Quality, Verification, And Packaging

Goal: make the MVP stable enough for daily use and private testing.

### Ticket MVP-027: Unit Test Core Time Logic

Priority: P0

Description:

Add tests for prayer ordering, next-prayer calculation, countdown, and notification schedule generation.

Acceptance Criteria:

- Tests cover before Fajr, between prayers, after Isha, and next-day transition.
- Tests cover before-offset notifications.
- Tests cover skipping past notification times.

### Ticket MVP-028: Integration Test Provider And Refresh Flow

Priority: P1

Description:

Test the refresh coordinator with mocked providers and mocked location.

Acceptance Criteria:

- Successful refresh updates state and cache.
- Failed refresh preserves existing schedule.
- Provider fallback behavior is tested.

### Ticket MVP-029: Manual QA Checklist

Priority: P0

Description:

Create and run a manual QA checklist.

Checklist:

- Fresh install.
- Location permission allowed.
- Location permission denied.
- Manual location.
- Refresh success.
- Refresh failure.
- Notification permission allowed.
- Notification permission denied.
- Menu bar display modes.
- Date rollover.
- Sleep/wake.
- Launch at login.

Acceptance Criteria:

- Checklist exists in the repo.
- MVP candidate build passes the checklist.
- Known issues are documented.

### Ticket MVP-030: Create Private Test Build

Priority: P1

Description:

Package a build for personal or small-group testing.

Acceptance Criteria:

- App archive/build is generated.
- Basic signing is configured.
- Install/run instructions are documented.
- Known limitations are included.

## 10. Suggested Milestones

### Milestone 1: Glanceable Shell

Included tickets:

- MVP-001
- MVP-002
- MVP-003
- MVP-004
- MVP-005
- MVP-006
- MVP-007
- MVP-008

Outcome:

The app runs in the menu bar and shows mocked prayer times with a working next-prayer display.

### Milestone 2: Real Prayer Times

Included tickets:

- MVP-010
- MVP-011
- MVP-012
- MVP-014
- MVP-015
- MVP-016
- MVP-017
- MVP-018
- MVP-019

Outcome:

The app fetches real prayer times using automatic or manual location and caches the result.

### Milestone 3: Reminders

Included tickets:

- MVP-009
- MVP-020
- MVP-021
- MVP-022
- MVP-023
- MVP-026
- MVP-027

Outcome:

The app can schedule reliable local reminders for prayer times.

### Milestone 4: Daily Driver MVP

Included tickets:

- MVP-024
- MVP-025
- MVP-028
- MVP-029
- MVP-030

Outcome:

The app is stable enough for private daily use.

## 11. Recommended Build Order

1. Build the menu bar shell with mocked data.
2. Implement the domain model and next-prayer logic.
3. Add the provider abstraction.
4. Implement AlAdhan provider.
5. Add location permission and manual override.
6. Add cache and refresh coordination.
7. Add notification preferences.
8. Schedule local notifications.
9. Add launch-at-login and lifecycle refresh.
10. Test, package, and use daily.

## 12. Future Enhancements

After MVP, consider:

- Official provider adapters for Malaysia, Singapore, Indonesia, Brunei, Turkey, UAE, and other countries.
- Prayer zone mapping for countries that use zones rather than raw coordinates.
- Ramadan mode with Imsak and fasting reminders.
- Jumu'ah reminders.
- Calendar export.
- Widgets.
- Apple Shortcuts support.
- Optional Athan audio.
- Multiple saved locations.
- Travel mode.
- High-latitude calculation controls.

## 13. Open Product Questions

- Should the menu bar label show countdown by default, or only the next prayer time?
- Should the app support Athan audio in MVP, or avoid it initially?
- Should manual location use city search, raw coordinates, or both?
- Which countries should receive official-source adapters first?
- Should the app be App Store-first, direct-download-first, or private-use-first?
- How transparent should source confidence be in the UI?

## 14. MVP Success Criteria

The MVP is successful when:

- A user can install the app and see prayer times in the menu bar within one minute.
- A user can understand which source is being used.
- A user can override location if automatic location is wrong.
- A user can enable a `10 minutes to Maghrib` reminder.
- Notifications fire at the expected local time.
- The app remains useful after relaunch or temporary network failure.

