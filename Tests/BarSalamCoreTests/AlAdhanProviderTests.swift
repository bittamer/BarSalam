import Foundation
import Testing
@testable import BarSalamCore

@Suite("AlAdhan provider")
struct AlAdhanProviderTests {
    @Test("Coordinate URL includes date, coordinates, and method")
    func coordinateURLIncludesDateCoordinatesAndMethod() throws {
        let provider = AlAdhanProvider(method: 20)
        let url = try provider.timingsURL(for: date(year: 2026, month: 4, day: 24), location: .mockJakarta)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let query = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })

        #expect(components.scheme == "https")
        #expect(components.host == "api.aladhan.com")
        #expect(components.path == "/v1/timings/24-04-2026")
        #expect(query["latitude"] == "-6.2088")
        #expect(query["longitude"] == "106.8456")
        #expect(query["method"] == "20")
    }

    @Test("Address URL is used when coordinates are unavailable")
    func addressURLIsUsedWhenCoordinatesAreUnavailable() throws {
        let provider = AlAdhanProvider()
        let location = LocationContext(
            city: "Bandung",
            countryCode: "ID",
            timezoneIdentifier: "Asia/Jakarta",
            isManual: true
        )

        let url = try provider.timingsURL(for: date(year: 2026, month: 4, day: 24), location: location)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let query = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })

        #expect(components.path == "/v1/timingsByAddress/24-04-2026")
        #expect(query["address"] == "Bandung, ID")
    }

    @Test("Response parses into normalized schedule")
    func responseParsesIntoNormalizedSchedule() throws {
        let schedule = try AlAdhanProvider.parseSchedule(
            Self.successfulResponse,
            requestedDate: date(year: 2026, month: 4, day: 24),
            fallbackLocation: .mockJakarta
        )

        #expect(schedule.sourceID == "aladhan")
        #expect(schedule.sourceDisplayName == "AlAdhan - Kementerian Agama Republik Indonesia")
        #expect(schedule.location.timezoneIdentifier == "Asia/Jakarta")
        #expect(schedule.orderedPrayers.map(\.name) == [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha])
        #expect(hourMinute(for: schedule.prayer(named: .fajr)?.date) == "04:36")
        #expect(hourMinute(for: schedule.prayer(named: .maghrib)?.date) == "17:51")
    }

    @Test("Missing timing throws provider error")
    func missingTimingThrowsProviderError() {
        #expect(throws: PrayerProviderError.self) {
            _ = try AlAdhanProvider.parseSchedule(
                Self.missingIshaResponse,
                requestedDate: date(year: 2026, month: 4, day: 24),
                fallbackLocation: .mockJakarta
            )
        }
    }

    private static let successfulResponse = Data(
        """
        {
          "code": 200,
          "status": "OK",
          "data": {
            "timings": {
              "Fajr": "04:36 (WIB)",
              "Sunrise": "05:50",
              "Dhuhr": "11:52",
              "Asr": "15:13",
              "Maghrib": "17:51",
              "Isha": "19:01"
            },
            "date": {
              "gregorian": {
                "date": "24-04-2026"
              }
            },
            "meta": {
              "timezone": "Asia/Jakarta",
              "method": {
                "name": "Kementerian Agama Republik Indonesia"
              }
            }
          }
        }
        """.utf8
    )

    private static let missingIshaResponse = Data(
        """
        {
          "code": 200,
          "status": "OK",
          "data": {
            "timings": {
              "Fajr": "04:36",
              "Sunrise": "05:50",
              "Dhuhr": "11:52",
              "Asr": "15:13",
              "Maghrib": "17:51"
            },
            "date": {
              "gregorian": {
                "date": "24-04-2026"
              }
            },
            "meta": {
              "timezone": "Asia/Jakarta"
            }
          }
        }
        """.utf8
    )
}

@Suite("Prayer provider registry")
struct PrayerProviderRegistryTests {
    @Test("Preferred provider wins when available")
    func preferredProviderWinsWhenAvailable() {
        let registry = PrayerTimeProviderRegistry(
            providers: [
                StubProvider(id: "fallback", displayName: "Fallback", supportedCountries: []),
                StubProvider(id: "preferred", displayName: "Preferred", supportedCountries: ["ID"])
            ],
            fallbackProviderID: "fallback"
        )

        let provider = registry.provider(for: .mockJakarta, preferredProviderID: "preferred")

        #expect(provider.id == "preferred")
    }

    @Test("Country provider wins before fallback")
    func countryProviderWinsBeforeFallback() {
        let registry = PrayerTimeProviderRegistry(
            providers: [
                StubProvider(id: "fallback", displayName: "Fallback", supportedCountries: []),
                StubProvider(id: "indonesia", displayName: "Indonesia", supportedCountries: ["ID"])
            ],
            fallbackProviderID: "fallback"
        )

        let provider = registry.provider(for: .mockJakarta)

        #expect(provider.id == "indonesia")
    }

    @Test("Fallback is used when no country provider matches")
    func fallbackIsUsedWhenNoCountryProviderMatches() {
        let registry = PrayerTimeProviderRegistry(
            providers: [
                StubProvider(id: "fallback", displayName: "Fallback", supportedCountries: []),
                StubProvider(id: "malaysia", displayName: "Malaysia", supportedCountries: ["MY"])
            ],
            fallbackProviderID: "fallback"
        )

        let provider = registry.provider(for: .mockJakarta)

        #expect(provider.id == "fallback")
    }

    @Test("Live registry uses MyQuran for Indonesia")
    func liveRegistryUsesMyQuranForIndonesia() {
        let provider = PrayerTimeProviderRegistry.live().provider(for: .mockJakarta)

        #expect(provider.id == MyQuranIndonesiaProvider.providerID)
    }

    @Test("Live registry uses Muslim World League preset for Japan")
    func liveRegistryUsesMuslimWorldLeaguePresetForJapan() {
        let location = LocationContext(
            latitude: 35.6762,
            longitude: 139.6503,
            city: "Tokyo",
            countryCode: "JP",
            timezoneIdentifier: "Asia/Tokyo",
            isManual: true
        )

        let provider = PrayerTimeProviderRegistry.live().provider(for: location)

        #expect(provider.id == JapanMuslimWorldLeagueProvider.providerID)
    }
}

private struct StubProvider: PrayerTimeProvider {
    var id: String
    var displayName: String
    var supportedCountries: [String]

    func schedule(for date: Date, location: LocationContext) async throws -> PrayerSchedule {
        PrayerScheduleFixtures.mockToday(now: date, location: location, sourceDisplayName: displayName)
    }
}

private func date(year: Int, month: Int, day: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
    return calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: year, month: month, day: day))!
}

private func hourMinute(for date: Date?) -> String? {
    guard let date else {
        return nil
    }

    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(identifier: "Asia/Jakarta")
    formatter.dateFormat = "HH:mm"
    return formatter.string(from: date)
}
