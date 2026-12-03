import BarSalamCore
import Foundation
import Testing
@testable import BarSalam

@Suite("Prayer refresh coordinator")
@MainActor
struct PrayerRefreshCoordinatorTests {
    @Test("Manual mock refresh uses manual location and returns today and tomorrow schedules")
    func manualMockRefreshUsesManualLocation() async throws {
        let coordinator = PrayerRefreshCoordinator(
            providerRegistry: PrayerTimeProviderRegistry(providers: [StubProvider(id: "fallback", displayName: "Fallback")]),
            locationProvider: StubLocationProvider(location: .mockJakarta)
        )
        let manualLocation = LocationContext(
            city: "Bandung",
            countryCode: "ID",
            timezoneIdentifier: "Asia/Jakarta",
            isManual: true
        )

        let result = try await coordinator.refresh(
            now: date(year: 2026, month: 4, day: 24, hour: 12),
            locationMode: .manual,
            manualLocation: manualLocation,
            sourceSelection: .mock
        )

        #expect(result.resolvedLocation.city == "Bandung")
        #expect(result.currentSchedule.location.city == "Bandung")
        #expect(result.tomorrowSchedule?.location.city == "Bandung")
        #expect(result.currentSchedule.sourceDisplayName == "Mock schedule")
    }

    @Test("Automatic refresh uses location provider")
    func automaticRefreshUsesLocationProvider() async throws {
        let automaticLocation = LocationContext(
            latitude: 1.3521,
            longitude: 103.8198,
            city: "Singapore",
            countryCode: "SG",
            timezoneIdentifier: "Asia/Singapore",
            isManual: false
        )
        let coordinator = PrayerRefreshCoordinator(
            providerRegistry: PrayerTimeProviderRegistry(providers: [StubProvider(id: "fallback", displayName: "Fallback")]),
            locationProvider: StubLocationProvider(location: automaticLocation)
        )

        let result = try await coordinator.refresh(
            now: date(year: 2026, month: 4, day: 24, hour: 12),
            locationMode: .automatic,
            manualLocation: .mockJakarta,
            sourceSelection: .mock
        )

        #expect(result.resolvedLocation.city == "Singapore")
        #expect(result.currentSchedule.location.city == "Singapore")
    }

    @Test("Tomorrow refresh uses resolved location time zone")
    func tomorrowRefreshUsesResolvedLocationTimeZone() async throws {
        let provider = RecordingProvider()
        let tokyoLocation = LocationContext(
            latitude: 35.6762,
            longitude: 139.6503,
            city: "Tokyo",
            countryCode: "JP",
            timezoneIdentifier: "Asia/Tokyo",
            isManual: true
        )
        let coordinator = PrayerRefreshCoordinator(
            providerRegistry: PrayerTimeProviderRegistry(providers: [provider]),
            locationProvider: StubLocationProvider(location: tokyoLocation)
        )
        let now = date(year: 2026, month: 4, day: 24, hour: 16, timeZoneIdentifier: "UTC")

        _ = try await coordinator.refresh(
            now: now,
            locationMode: .manual,
            manualLocation: tokyoLocation,
            sourceSelection: .automatic
        )

        let tomorrowRequest = try #require(provider.requestedDates.dropFirst().first)
        let tokyoCalendar = calendar(timeZoneIdentifier: "Asia/Tokyo")
        let expectedTomorrow = date(year: 2026, month: 4, day: 26, hour: 0, timeZoneIdentifier: "Asia/Tokyo")

        #expect(tokyoCalendar.isDate(tomorrowRequest, inSameDayAs: expectedTomorrow))
    }

    @Test("Manual refresh adopts the provider time zone and requests the location's local day")
    func manualRefreshAdoptsProviderTimeZone() async throws {
        let provider = TimeZoneReportingProvider(reportedTimeZoneIdentifier: "America/Los_Angeles")
        let manualLocation = LocationContext(
            city: "Los Angeles",
            countryCode: "US",
            timezoneIdentifier: "Asia/Jakarta",
            isManual: true
        )
        let coordinator = PrayerRefreshCoordinator(
            providerRegistry: PrayerTimeProviderRegistry(providers: [provider], fallbackProviderID: provider.id),
            locationProvider: StubLocationProvider(location: .mockJakarta)
        )
        // 02:00 on 24 April in Jakarta is still 12:00 on 23 April in Los Angeles.
        let now = date(year: 2026, month: 4, day: 24, hour: 2, timeZoneIdentifier: "Asia/Jakarta")

        let result = try await coordinator.refresh(
            now: now,
            locationMode: .manual,
            manualLocation: manualLocation,
            sourceSelection: .automatic
        )

        let losAngelesCalendar = calendar(timeZoneIdentifier: "America/Los_Angeles")
        #expect(result.resolvedLocation.timezoneIdentifier == "America/Los_Angeles")
        #expect(result.currentSchedule.location.timezoneIdentifier == "America/Los_Angeles")
        #expect(result.currentSchedule.date == date(year: 2026, month: 4, day: 23, hour: 0, timeZoneIdentifier: "America/Los_Angeles"))
        #expect(result.tomorrowSchedule?.date == date(year: 2026, month: 4, day: 24, hour: 0, timeZoneIdentifier: "America/Los_Angeles"))
        #expect(losAngelesCalendar.isDate(result.currentSchedule.date, inSameDayAs: now))
        #expect(provider.requestedDayTexts == ["2026-04-24", "2026-04-23", "2026-04-24"])
    }

    @Test("Refresh does not request again when the provider time zone keeps the same local day")
    func refreshDoesNotRequestAgainWhenLocalDayMatches() async throws {
        let provider = TimeZoneReportingProvider(reportedTimeZoneIdentifier: "Asia/Tokyo")
        let manualLocation = LocationContext(
            city: "Tokyo",
            countryCode: "JP",
            timezoneIdentifier: "Asia/Jakarta",
            isManual: true
        )
        let coordinator = PrayerRefreshCoordinator(
            providerRegistry: PrayerTimeProviderRegistry(providers: [provider], fallbackProviderID: provider.id),
            locationProvider: StubLocationProvider(location: .mockJakarta)
        )

        let result = try await coordinator.refresh(
            now: date(year: 2026, month: 4, day: 24, hour: 12, timeZoneIdentifier: "Asia/Jakarta"),
            locationMode: .manual,
            manualLocation: manualLocation,
            sourceSelection: .automatic
        )

        #expect(result.resolvedLocation.timezoneIdentifier == "Asia/Tokyo")
        #expect(provider.requestedDayTexts == ["2026-04-24", "2026-04-25"])
    }

    @Test("Provider failure is surfaced")
    func providerFailureIsSurfaced() async {
        let coordinator = PrayerRefreshCoordinator(
            providerRegistry: PrayerTimeProviderRegistry(
                providers: [FailingProvider()],
                fallbackProviderID: "failing"
            ),
            locationProvider: StubLocationProvider(location: .mockJakarta)
        )

        await #expect(throws: PrayerProviderError.self) {
            _ = try await coordinator.refresh(
                now: date(year: 2026, month: 4, day: 24, hour: 12),
                locationMode: .manual,
                manualLocation: .mockJakarta,
                sourceSelection: .automatic
            )
        }
    }

    private func date(year: Int, month: Int, day: Int, hour: Int) -> Date {
        date(year: year, month: month, day: day, hour: hour, timeZoneIdentifier: "Asia/Jakarta")
    }

    private func date(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        timeZoneIdentifier: String
    ) -> Date {
        let calendar = calendar(timeZoneIdentifier: timeZoneIdentifier)
        return calendar.date(
            from: DateComponents(
                timeZone: calendar.timeZone,
                year: year,
                month: month,
                day: day,
                hour: hour
            )
        )!
    }

    private func calendar(timeZoneIdentifier: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneIdentifier)!
        return calendar
    }
}

@MainActor
private final class StubLocationProvider: LocationProviding {
    var authorizationStatusDescription: String { "Allowed" }
    private let location: LocationContext

    init(location: LocationContext) {
        self.location = location
    }

    func currentLocation() async throws -> LocationContext {
        location
    }
}

private struct StubProvider: PrayerTimeProvider {
    var id: String
    var displayName: String
    var supportedCountries: [String]

    init(id: String, displayName: String, supportedCountries: [String] = []) {
        self.id = id
        self.displayName = displayName
        self.supportedCountries = supportedCountries
    }

    func schedule(for date: Date, location: LocationContext) async throws -> PrayerSchedule {
        PrayerScheduleFixtures.mockToday(
            now: date,
            location: location,
            sourceDisplayName: displayName
        )
    }
}

private final class RecordingProvider: PrayerTimeProvider, @unchecked Sendable {
    var id = "recording"
    var displayName = "Recording"
    var supportedCountries: [String] = []
    var requestedDates: [Date] = []

    func schedule(for date: Date, location: LocationContext) async throws -> PrayerSchedule {
        requestedDates.append(date)
        return PrayerScheduleFixtures.mockToday(
            now: date,
            location: location,
            sourceDisplayName: displayName
        )
    }
}

/// Mirrors the network providers: the requested day is derived from the caller's time zone,
/// while the returned schedule is expressed in the time zone the provider knows for the place.
private final class TimeZoneReportingProvider: PrayerTimeProvider, @unchecked Sendable {
    let id = "time-zone-reporting"
    let displayName = "Time zone reporting"
    let supportedCountries: [String] = []
    private let reportedTimeZoneIdentifier: String
    private(set) var requestedDayTexts: [String] = []

    init(reportedTimeZoneIdentifier: String) {
        self.reportedTimeZoneIdentifier = reportedTimeZoneIdentifier
    }

    func schedule(for date: Date, location: LocationContext) async throws -> PrayerSchedule {
        var requestCalendar = Calendar(identifier: .gregorian)
        requestCalendar.timeZone = TimeZone(identifier: location.timezoneIdentifier)!
        let requestedDay = requestCalendar.dateComponents([.year, .month, .day], from: date)
        requestedDayTexts.append(
            String(format: "%04d-%02d-%02d", requestedDay.year!, requestedDay.month!, requestedDay.day!)
        )

        var reportedCalendar = Calendar(identifier: .gregorian)
        reportedCalendar.timeZone = TimeZone(identifier: reportedTimeZoneIdentifier)!
        let startOfDay = reportedCalendar.date(
            from: DateComponents(
                timeZone: reportedCalendar.timeZone,
                year: requestedDay.year,
                month: requestedDay.month,
                day: requestedDay.day
            )
        )!

        var reportedLocation = location
        reportedLocation.timezoneIdentifier = reportedTimeZoneIdentifier

        return PrayerSchedule(
            date: startOfDay,
            location: reportedLocation,
            sourceID: id,
            sourceDisplayName: displayName,
            fetchedAt: date,
            prayers: [
                PrayerTime(name: .dhuhr, date: reportedCalendar.date(bySettingHour: 12, minute: 0, second: 0, of: startOfDay)!)
            ]
        )
    }
}

private struct FailingProvider: PrayerTimeProvider {
    var id = "failing"
    var displayName = "Failing"
    var supportedCountries: [String] = []

    func schedule(for date: Date, location: LocationContext) async throws -> PrayerSchedule {
        throw PrayerProviderError.invalidResponse
    }
}
