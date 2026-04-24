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

## Known Residual Risks

- [ ] Official country-specific sources are not implemented yet.
- [ ] Manual coordinate entry is not implemented yet.
- [ ] Full App Store signing/notarization is not implemented yet.
- [ ] `xcodebuild` verification requires full Xcode to be selected.
