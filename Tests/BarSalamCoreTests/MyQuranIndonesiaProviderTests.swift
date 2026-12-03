import Foundation
import Testing
@testable import BarSalamCore

@Suite("MyQuran Indonesia provider")
struct MyQuranIndonesiaProviderTests {
    @Test("Search and schedule URLs use MyQuran v2 endpoints")
    func searchAndScheduleURLsUseMyQuranV2Endpoints() throws {
        let provider = MyQuranIndonesiaProvider()

        let searchURL = try provider.searchURL(for: "Bandung")
        #expect(searchURL.absoluteString == "https://api.myquran.com/v2/sholat/kota/cari/Bandung")

        let scheduleURL = try provider.scheduleURL(
            for: date(year: 2026, month: 4, day: 24),
            cityID: "1219",
            location: bandungLocation
        )
        #expect(scheduleURL.absoluteString == "https://api.myquran.com/v2/sholat/jadwal/1219/2026/04/24")
    }

    @Test("Response parses into normalized Indonesian schedule")
    func responseParsesIntoNormalizedIndonesianSchedule() throws {
        let schedule = try MyQuranIndonesiaProvider.parseSchedule(
            Self.jakartaScheduleResponse,
            requestedDate: date(year: 2026, month: 4, day: 24),
            fallbackLocation: .mockJakarta,
            matchedCityName: "KOTA JAKARTA"
        )

        #expect(schedule.sourceID == MyQuranIndonesiaProvider.providerID)
        #expect(schedule.sourceDisplayName == "MyQuran / Kemenag Bimas Islam - Jakarta")
        #expect(schedule.location.city == "Jakarta")
        #expect(schedule.location.region == "DKI JAKARTA")
        #expect(schedule.location.countryCode == "ID")
        #expect(schedule.location.timezoneIdentifier == "Asia/Jakarta")
        #expect(schedule.orderedPrayers.map(\.name) == [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha])
        #expect(hourMinute(for: schedule.prayer(named: .fajr)?.date, timezoneIdentifier: "Asia/Jakarta") == "04:37")
        #expect(hourMinute(for: schedule.prayer(named: .maghrib)?.date, timezoneIdentifier: "Asia/Jakarta") == "17:52")
    }

    @Test("Western Indonesia schedule ignores unrelated fallback time zone")
    func westernIndonesiaScheduleIgnoresUnrelatedFallbackTimeZone() throws {
        let fallbackLocation = LocationContext(
            city: "Jakarta",
            region: nil,
            countryCode: "ID",
            timezoneIdentifier: "Asia/Tokyo",
            isManual: true
        )

        let schedule = try MyQuranIndonesiaProvider.parseSchedule(
            Self.jakartaScheduleResponse,
            requestedDate: date(year: 2026, month: 4, day: 24),
            fallbackLocation: fallbackLocation,
            matchedCityName: "KOTA JAKARTA"
        )

        #expect(schedule.location.timezoneIdentifier == "Asia/Jakarta")
        #expect(hourMinute(for: schedule.prayer(named: .fajr)?.date, timezoneIdentifier: "Asia/Jakarta") == "04:37")
    }

    @Test("Western Indonesia schedule ignores another Indonesian fallback time zone")
    func westernIndonesiaScheduleIgnoresOtherIndonesianFallbackTimeZone() throws {
        let fallbackLocation = LocationContext(
            city: "Jakarta",
            region: nil,
            countryCode: "ID",
            timezoneIdentifier: "Asia/Makassar",
            isManual: true
        )

        let schedule = try MyQuranIndonesiaProvider.parseSchedule(
            Self.jakartaScheduleResponse,
            requestedDate: date(year: 2026, month: 4, day: 24),
            fallbackLocation: fallbackLocation,
            matchedCityName: "KOTA JAKARTA"
        )

        #expect(schedule.location.timezoneIdentifier == "Asia/Jakarta")
        #expect(hourMinute(for: schedule.prayer(named: .fajr)?.date, timezoneIdentifier: "Asia/Jakarta") == "04:37")
    }

    @Test("Province decides the Indonesian time zone", arguments: [
        ("GORONTALO", "Asia/Makassar"),
        ("SULAWESI SELATAN", "Asia/Makassar"),
        ("BALI", "Asia/Makassar"),
        ("KALIMANTAN TIMUR", "Asia/Makassar"),
        ("KALIMANTAN BARAT", "Asia/Jakarta"),
        ("KALIMANTAN TENGAH", "Asia/Jakarta"),
        ("MALUKU UTARA", "Asia/Jayapura"),
        ("PAPUA BARAT", "Asia/Jayapura")
    ])
    func provinceDecidesIndonesianTimeZone(province: String, expectedTimeZoneIdentifier: String) throws {
        let response = Data(
            String(decoding: Self.jakartaScheduleResponse, as: UTF8.self)
                .replacingOccurrences(of: "DKI JAKARTA", with: province)
                .utf8
        )

        let schedule = try MyQuranIndonesiaProvider.parseSchedule(
            response,
            requestedDate: date(year: 2026, month: 4, day: 24),
            fallbackLocation: .mockJakarta,
            matchedCityName: "KOTA TEST"
        )

        #expect(schedule.location.timezoneIdentifier == expectedTimeZoneIdentifier)
        #expect(hourMinute(for: schedule.prayer(named: .fajr)?.date, timezoneIdentifier: expectedTimeZoneIdentifier) == "04:37")
    }

    @Test("Schedule searches city and prefers city municipality match")
    func scheduleSearchesCityAndPrefersCityMunicipalityMatch() async throws {
        let loader = MyQuranMockLoader()
        let provider = MyQuranIndonesiaProvider(dataLoader: loader)

        let schedule = try await provider.schedule(
            for: date(year: 2026, month: 4, day: 24),
            location: bandungLocation
        )

        #expect(schedule.location.city == "Bandung")
        #expect(schedule.location.region == "JAWA BARAT")
        #expect(schedule.sourceDisplayName == "MyQuran / Kemenag Bimas Islam - Bandung")
        #expect(loader.requestedURLs.map(\.path) == [
            "/v2/sholat/kota/cari/Bandung",
            "/v2/sholat/jadwal/1219/2026/04/24"
        ])
    }

    private static let jakartaScheduleResponse = Data(
        """
        {
          "status": true,
          "request": {
            "path": "/sholat/jadwal/1301/2026/04/24"
          },
          "data": {
            "id": 1301,
            "lokasi": "KOTA JAKARTA",
            "daerah": "DKI JAKARTA",
            "jadwal": {
              "tanggal": "Jumat, 24/04/2026",
              "imsak": "04:27",
              "subuh": "04:37",
              "terbit": "05:50",
              "dhuha": "06:18",
              "dzuhur": "11:54",
              "ashar": "15:14",
              "maghrib": "17:52",
              "isya": "19:02",
              "date": "2026-04-24"
            }
          }
        }
        """.utf8
    )
}

private final class MyQuranMockLoader: HTTPDataLoading, @unchecked Sendable {
    var requestedURLs: [URL] = []

    func data(from url: URL) async throws -> (Data, URLResponse) {
        requestedURLs.append(url)

        let data: Data
        if url.path == "/v2/sholat/kota/cari/Bandung" {
            data = Data(
                """
                {
                  "status": true,
                  "data": [
                    { "id": "1201", "lokasi": "KAB. BANDUNG" },
                    { "id": "1219", "lokasi": "KOTA BANDUNG" }
                  ]
                }
                """.utf8
            )
        } else if url.path == "/v2/sholat/jadwal/1219/2026/04/24" {
            data = Data(
                """
                {
                  "status": true,
                  "data": {
                    "id": 1219,
                    "lokasi": "KOTA BANDUNG",
                    "daerah": "JAWA BARAT",
                    "jadwal": {
                      "subuh": "04:32",
                      "terbit": "05:51",
                      "dzuhur": "11:48",
                      "ashar": "15:10",
                      "maghrib": "17:45",
                      "isya": "18:56",
                      "date": "2026-04-24"
                    }
                  }
                }
                """.utf8
            )
        } else {
            throw PrayerProviderError.invalidURL
        }

        return (data, httpResponse(for: url))
    }
}

private let bandungLocation = LocationContext(
    city: "Bandung",
    region: "West Java",
    countryCode: "ID",
    timezoneIdentifier: "Asia/Jakarta",
    isManual: true
)

private func date(year: Int, month: Int, day: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
    return calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: year, month: month, day: day))!
}

private func hourMinute(for date: Date?, timezoneIdentifier: String) -> String? {
    guard let date else {
        return nil
    }

    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(identifier: timezoneIdentifier)
    formatter.dateFormat = "HH:mm"
    return formatter.string(from: date)
}

private func httpResponse(for url: URL, statusCode: Int = 200) -> URLResponse {
    HTTPURLResponse(
        url: url,
        statusCode: statusCode,
        httpVersion: nil,
        headerFields: nil
    )!
}
