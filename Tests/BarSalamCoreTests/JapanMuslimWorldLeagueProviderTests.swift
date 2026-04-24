import Foundation
import Testing
@testable import BarSalamCore

@Suite("Japan Muslim World League provider")
struct JapanMuslimWorldLeagueProviderTests {
    @Test("Schedule delegates to AlAdhan with Muslim World League method")
    func scheduleDelegatesToAlAdhanWithMuslimWorldLeagueMethod() async throws {
        let loader = JapanProviderMockLoader()
        let provider = JapanMuslimWorldLeagueProvider(dataLoader: loader)

        let schedule = try await provider.schedule(
            for: tokyoDate(year: 2026, month: 4, day: 24),
            location: tokyoLocation
        )

        let requestedURL = try #require(loader.requestedURLs.first)
        let components = try #require(URLComponents(url: requestedURL, resolvingAgainstBaseURL: false))
        let query = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })

        #expect(components.host == "api.aladhan.com")
        #expect(components.path == "/v1/timings/24-04-2026")
        #expect(query["latitude"] == "35.6762")
        #expect(query["longitude"] == "139.6503")
        #expect(query["method"] == "3")
        #expect(schedule.sourceID == JapanMuslimWorldLeagueProvider.providerID)
        #expect(schedule.sourceDisplayName == "AlAdhan - Muslim World League (Japan preset)")
        #expect(schedule.location.countryCode == "JP")
        #expect(schedule.location.timezoneIdentifier == "Asia/Tokyo")
        #expect(tokyoHourMinute(for: schedule.prayer(named: .maghrib)?.date) == "18:20")
    }

    @Test("Non-Japan locations are rejected")
    func nonJapanLocationsAreRejected() async {
        let provider = JapanMuslimWorldLeagueProvider(dataLoader: JapanProviderMockLoader())

        await #expect(throws: PrayerProviderError.self) {
            _ = try await provider.schedule(
                for: tokyoDate(year: 2026, month: 4, day: 24),
                location: .mockJakarta
            )
        }
    }
}

private final class JapanProviderMockLoader: HTTPDataLoading, @unchecked Sendable {
    var requestedURLs: [URL] = []

    func data(from url: URL) async throws -> (Data, URLResponse) {
        requestedURLs.append(url)

        let data = Data(
            """
            {
              "code": 200,
              "status": "OK",
              "data": {
                "timings": {
                  "Fajr": "03:43",
                  "Sunrise": "04:57",
                  "Dhuhr": "11:41",
                  "Asr": "15:24",
                  "Maghrib": "18:20",
                  "Isha": "19:28"
                },
                "date": {
                  "gregorian": {
                    "date": "24-04-2026"
                  }
                },
                "meta": {
                  "timezone": "Asia/Tokyo",
                  "method": {
                    "name": "Muslim World League"
                  }
                }
              }
            }
            """.utf8
        )

        return (data, japanHTTPResponse(for: url))
    }
}

private let tokyoLocation = LocationContext(
    latitude: 35.6762,
    longitude: 139.6503,
    city: "Tokyo",
    countryCode: "JP",
    timezoneIdentifier: "Asia/Tokyo",
    isManual: true
)

private func tokyoDate(year: Int, month: Int, day: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: year, month: month, day: day))!
}

private func tokyoHourMinute(for date: Date?) -> String? {
    guard let date else {
        return nil
    }

    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(identifier: "Asia/Tokyo")
    formatter.dateFormat = "HH:mm"
    return formatter.string(from: date)
}

private func japanHTTPResponse(for url: URL, statusCode: Int = 200) -> URLResponse {
    HTTPURLResponse(
        url: url,
        statusCode: statusCode,
        httpVersion: nil,
        headerFields: nil
    )!
}
