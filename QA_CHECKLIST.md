# BarSalam MVP Manual QA Checklist

Run this checklist against a packaged build from `scripts/package_app.sh`.

## Fresh Install

- [ ] Delete any existing `.build/BarSalam.app`.
- [ ] Run `scripts/package_app.sh`.
- [ ] Open `.build/BarSalam.app`.
- [ ] Confirm BarSalam appears in the menu bar.
- [ ] Confirm no Dock icon is shown.
- [ ] Confirm the popover opens from the menu bar item.

## Menu Bar And Popover

- [ ] Confirm the next prayer summary is visible.
- [ ] Confirm all six entries are shown: Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha.
- [ ] Confirm the next prayer row is highlighted.
- [ ] Confirm source and location metadata are visible.
- [ ] Click refresh and confirm loading state appears briefly or schedule updates.
- [ ] Confirm Settings opens from the popover.
- [ ] Confirm Quit exits the app.

## Display Settings

- [ ] Set menu bar display to `Icon Only`.
- [ ] Set menu bar display to `Next Prayer`.
- [ ] Set menu bar display to `Countdown`.
- [ ] Quit and relaunch.
- [ ] Confirm the selected display mode persists.

## Location

- [ ] Set location mode to `Automatic`.
- [ ] If prompted, allow location access.
- [ ] Confirm permission status updates.
- [ ] Confirm current location text updates after refresh.
- [ ] Deny location permission in macOS Settings and relaunch.
- [ ] Confirm a clear error or fallback state is shown.
- [ ] Set location mode to `Manual`.
- [ ] Enter a city and country code.
- [ ] Refresh and confirm the manual location is used.

## Source And Cache

- [ ] Set source to `Mock schedule`.
- [ ] Confirm mock schedule appears.
- [ ] Set source to `AlAdhan`.
- [ ] Refresh and confirm the active source changes after successful fetch.
- [ ] Quit and relaunch.
- [ ] Confirm cached data appears before or during refresh.
- [ ] Disconnect network and refresh.
- [ ] Confirm existing/cached data remains visible with a concise error.

## Notifications

- [ ] Enable prayer reminders.
- [ ] Allow notification permission if prompted.
- [ ] Confirm permission status updates.
- [ ] Enable `At time` and `10 min before` for Maghrib.
- [ ] Confirm schedule summary shows reminders scheduled when future reminders exist.
- [ ] Disable prayer reminders.
- [ ] Confirm schedule summary says reminders are off.
- [ ] Confirm sunrise is off unless explicitly enabled.

## Lifecycle

- [ ] Enable `Launch at login`.
- [ ] Confirm status shows On or Requires approval.
- [ ] Disable `Launch at login`.
- [ ] Confirm status changes.
- [ ] Sleep and wake the Mac.
- [ ] Confirm BarSalam remains running and refreshes or keeps current data visible.
- [ ] Leave the app running across midnight or simulate a date rollover.
- [ ] Confirm schedule refreshes for the new day.

## Widget Installation

- [ ] Delete any existing `.build/BarSalam.app`.
- [ ] Confirm Xcode has an Apple Development team/certificate available; app-group widgets require a signed build for real installation QA.
- [ ] Run `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer scripts/package_app.sh`.
- [ ] Open `.build/BarSalam.app` once so macOS registers the embedded widget extension.
- [ ] Open the macOS widget gallery.
- [ ] Confirm BarSalam appears as a widget provider.
- [ ] Confirm small and medium widget sizes are available.
- [ ] Add the small widget to the Desktop.
- [ ] Add the medium widget to Notification Center.
- [ ] Confirm neither widget is blank after the first timeline load.
- [ ] Click or tap a widget and confirm BarSalam opens through `barsalam://open`.

## Widget Data Refresh

- [ ] Set location mode to `Automatic`, allow location access if prompted, and refresh.
- [ ] Confirm the widget shows the updated automatic location, source, and prayer times.
- [ ] Confirm the menu bar title and popover still update normally after the same refresh.
- [ ] Set location mode to `Manual`.
- [ ] Enter a different city and country code.
- [ ] Refresh.
- [ ] Confirm the widget reflects the manual location and selected source after the app refreshes.
- [ ] Change the prayer source.
- [ ] Refresh.
- [ ] Confirm the widget source label and prayer times update without removing and re-adding the widget.

## Widget State Fixtures

Use `scripts/seed_widget_snapshot.swift` to seed widget snapshot states without needing to force real provider failures. After seeding, remove and re-add the widget or wait for WidgetKit to request a new timeline if the visible widget does not refresh immediately.

- [ ] Run `scripts/seed_widget_snapshot.swift missing`.
- [ ] Confirm the widget renders the no-data state.
- [ ] Run `scripts/seed_widget_snapshot.swift empty`.
- [ ] Confirm the widget asks the user to open BarSalam.
- [ ] Run `scripts/seed_widget_snapshot.swift stale`.
- [ ] Confirm the widget marks cached/stale data clearly and does not present it as fresh official data.
- [ ] Run `scripts/seed_widget_snapshot.swift error`.
- [ ] Confirm the widget shows a concise error state.
- [ ] Run `scripts/seed_widget_snapshot.swift corrupt`.
- [ ] Confirm the widget shows the corrupt-data fallback state.
- [ ] Run `scripts/seed_widget_snapshot.swift normal`.
- [ ] Confirm the widget returns to a normal schedule state.

## Widget Visual QA

- [ ] Check the small widget on the Desktop in light mode.
- [ ] Check the small widget on the Desktop in dark mode.
- [ ] Check the medium widget in Notification Center in light mode.
- [ ] Check the medium widget in Notification Center in dark mode.
- [ ] Run `scripts/seed_widget_snapshot.swift long-location`.
- [ ] Confirm long location text fits without overlapping the next-prayer content.
- [ ] Switch macOS between 12-hour and 24-hour time display if available.
- [ ] Confirm prayer rows remain legible and aligned.
- [ ] Check tinted or accented widget rendering if the current macOS appearance exposes that mode.
- [ ] Capture screenshots for any visual regression before changing code.

## Known Residual Risks

- [ ] Official country-specific sources are not implemented yet.
- [ ] Manual coordinate entry is not implemented yet.
- [ ] Full App Store signing/notarization is not implemented yet.
- [ ] `xcodebuild` verification requires Xcode 26.5 through `DEVELOPER_DIR` or `xcode-select`.
