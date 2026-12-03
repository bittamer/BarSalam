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

private struct FailingProvider: PrayerTimeProvider {
    var id = "failing"
    var displayName = "Failing"
    var supportedCountries: [String] = []

    func schedule(for date: Date, location: LocationContext) async throws -> PrayerSchedule {
        throw PrayerProviderError.invalidResponse
    }
}
