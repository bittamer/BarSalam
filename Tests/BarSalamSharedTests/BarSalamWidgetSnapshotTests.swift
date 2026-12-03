import BarSalamCore
import Foundation
import Testing
@testable import BarSalamShared

@Suite("BarSalam widget snapshot")
struct BarSalamWidgetSnapshotTests {
    @Test("Empty snapshot represents no widget data")
    func emptySnapshotRepresentsNoWidgetData() {
        let savedAt = date(year: 2026, month: 5, day: 29, hour: 8, timeZoneIdentifier: "Asia/Tokyo")
        let snapshot = BarSalamWidgetSnapshot.empty(savedAt: savedAt)

        #expect(snapshot.schemaVersion == BarSalamWidgetSnapshot.currentSchemaVersion)
        #expect(snapshot.savedAt == savedAt)
        #expect(snapshot.currentSchedule == nil)
        #expect(snapshot.tomorrowSchedule == nil)
        #expect(snapshot.locationDisplayName == BarSalamWidgetConstants.placeholderLocation)
        #expect(snapshot.sourceDisplayName == BarSalamWidgetConstants.placeholderSource)
        #expect(snapshot.hasScheduleData == false)
        #expect(snapshot.isExpired(now: savedAt, calendar: calendar("Asia/Tokyo")))
    }

    @Test("Populated snapshot encodes and decodes")
    func populatedSnapshotEncodesAndDecodes() throws {
        let savedAt = date(year: 2026, month: 5, day: 29, hour: 8, timeZoneIdentifier: "Asia/Tokyo")
        let currentSchedule = schedule(
            date: savedAt,
            city: "Tokyo",
            timeZoneIdentifier: "Asia/Tokyo"
        )
        let tomorrowSchedule = schedule(
            date: date(year: 2026, month: 5, day: 30, hour: 8, timeZoneIdentifier: "Asia/Tokyo"),
            city: "Tokyo",
            timeZoneIdentifier: "Asia/Tokyo"
        )
        let snapshot = BarSalamWidgetSnapshot(
            savedAt: savedAt,
            currentSchedule: currentSchedule,
            tomorrowSchedule: tomorrowSchedule,
            locationDisplayName: "Tokyo, JP",
            sourceDisplayName: "Test Source",
            isShowingCachedSchedule: true,
            errorMessage: "Refresh failed"
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(BarSalamWidgetSnapshot.self, from: data)

        #expect(decoded == snapshot)
    }

    @Test("Decoder tolerates payloads missing optional fields")
    func decoderToleratesPayloadsMissingOptionalFields() throws {
        let data = Data(
            """
            {
              "schemaVersion": 1,
              "savedAt": 0,
              "locationDisplayName": "Unknown location",
              "sourceDisplayName": "No source selected",
              "isShowingCachedSchedule": false
            }
            """.utf8
        )

        let decoded = try JSONDecoder().decode(BarSalamWidgetSnapshot.self, from: data)

        #expect(decoded.schemaVersion == 1)
        #expect(decoded.savedAt == Date(timeIntervalSinceReferenceDate: 0))
        #expect(decoded.currentSchedule == nil)
        #expect(decoded.tomorrowSchedule == nil)
        #expect(decoded.errorMessage == nil)
        #expect(decoded.hasScheduleData == false)
    }

    @Test("Current schedule is stale when it is not the same local day")
    func currentScheduleIsStaleWhenNotSameLocalDay() {
        let tokyoCalendar = calendar("Asia/Tokyo")
        let scheduleDate = date(year: 2026, month: 5, day: 29, hour: 8, timeZoneIdentifier: "Asia/Tokyo")
        let sameDay = date(year: 2026, month: 5, day: 29, hour: 23, timeZoneIdentifier: "Asia/Tokyo")
        let nextDay = date(year: 2026, month: 5, day: 30, hour: 1, timeZoneIdentifier: "Asia/Tokyo")
        let snapshot = BarSalamWidgetSnapshot(
            savedAt: scheduleDate,
            currentSchedule: schedule(date: scheduleDate, city: "Tokyo", timeZoneIdentifier: "Asia/Tokyo")
        )

        #expect(snapshot.isStale(now: sameDay, calendar: tokyoCalendar) == false)
        #expect(snapshot.isStale(now: nextDay, calendar: tokyoCalendar))
    }

    @Test("Expiration can use tomorrow schedule after day rollover")
    func expirationCanUseTomorrowScheduleAfterDayRollover() {
        let jakartaCalendar = calendar("Asia/Jakarta")
        let yesterday = date(year: 2026, month: 5, day: 28, hour: 8, timeZoneIdentifier: "Asia/Jakarta")
        let today = date(year: 2026, month: 5, day: 29, hour: 8, timeZoneIdentifier: "Asia/Jakarta")
        let snapshot = BarSalamWidgetSnapshot(
            savedAt: yesterday,
            currentSchedule: schedule(date: yesterday, city: "Jakarta", timeZoneIdentifier: "Asia/Jakarta"),
            tomorrowSchedule: schedule(date: today, city: "Jakarta", timeZoneIdentifier: "Asia/Jakarta")
        )

        #expect(snapshot.isStale(now: today, calendar: jakartaCalendar))
        #expect(snapshot.hasUsableSchedule(now: today, calendar: jakartaCalendar))
        #expect(snapshot.isExpired(now: today, calendar: jakartaCalendar) == false)
    }

    @Test("Staleness uses the injected calendar time zone")
    func stalenessUsesInjectedCalendarTimeZone() {
        let scheduleDate = date(year: 2026, month: 5, day: 29, hour: 23, timeZoneIdentifier: "UTC")
        let now = date(year: 2026, month: 5, day: 30, hour: 0, timeZoneIdentifier: "UTC")
        let snapshot = BarSalamWidgetSnapshot(
            savedAt: scheduleDate,
            currentSchedule: schedule(date: scheduleDate, city: "Tokyo", timeZoneIdentifier: "Asia/Tokyo")
        )

        #expect(snapshot.isStale(now: now, calendar: calendar("UTC")))
        #expect(snapshot.isStale(now: now, calendar: calendar("Asia/Tokyo")) == false)
    }

    @Test("Default staleness uses schedule time zone")
    func defaultStalenessUsesScheduleTimeZone() {
        let scheduleDate = date(year: 2026, month: 5, day: 29, hour: 23, timeZoneIdentifier: "UTC")
        let now = date(year: 2026, month: 5, day: 30, hour: 0, timeZoneIdentifier: "UTC")
        let snapshot = BarSalamWidgetSnapshot(
            savedAt: scheduleDate,
            currentSchedule: schedule(date: scheduleDate, city: "Tokyo", timeZoneIdentifier: "Asia/Tokyo")
        )

        #expect(snapshot.isStale(now: now) == false)
        #expect(snapshot.isExpired(now: now) == false)
    }
}

private func schedule(
    date: Date,
    city: String,
    timeZoneIdentifier: String
) -> PrayerSchedule {
    PrayerSchedule(
        date: date,
        location: LocationContext(
            city: city,
            countryCode: "ID",
            timezoneIdentifier: timeZoneIdentifier,
            isManual: true
        ),
        sourceID: "test",
        sourceDisplayName: "Test Source",
        fetchedAt: date,
        prayers: []
    )
}

private func calendar(_ timeZoneIdentifier: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: timeZoneIdentifier)!
    return calendar
}

private func date(
    year: Int,
    month: Int,
    day: Int,
    hour: Int,
    timeZoneIdentifier: String
) -> Date {
    let timeZone = TimeZone(identifier: timeZoneIdentifier)!
    return Calendar(identifier: .gregorian).date(
        from: DateComponents(
            timeZone: timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour
        )
    )!
}
