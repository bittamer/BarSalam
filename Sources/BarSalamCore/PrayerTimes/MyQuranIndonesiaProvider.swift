import Foundation

public struct MyQuranIndonesiaProvider: PrayerTimeProvider {
    public static let providerID = "myquran_indonesia"

    public let id = providerID
    public let displayName = "MyQuran / Kemenag Bimas Islam"
    public let supportedCountries = ["ID"]

    private let dataLoader: any HTTPDataLoading

    public init(dataLoader: any HTTPDataLoading = URLSession.shared) {
        self.dataLoader = dataLoader
    }

    public func schedule(
        for date: Date,
        location: LocationContext
    ) async throws -> PrayerSchedule {
        guard location.countryCode?.uppercased() == "ID" else {
            throw PrayerProviderError.unsupportedLocation("MyQuran Indonesia only supports Indonesian locations.")
        }

        let city = location.city ?? location.region

        guard let city, !city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw PrayerProviderError.unsupportedLocation("MyQuran Indonesia requires an Indonesian city or region.")
        }

        let cityMatch = try await cityID(for: city)
        let scheduleURL = try scheduleURL(for: date, cityID: cityMatch.id, location: location)
        let (data, response) = try await dataLoader.data(from: scheduleURL)
        try validateHTTPResponse(response)

        return try Self.parseSchedule(
            data,
            requestedDate: date,
            fallbackLocation: location,
            matchedCityName: cityMatch.name
        )
    }

    public func searchURL(for city: String) throws -> URL {
        let encodedCity = city.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? city
        guard let url = URL(string: "https://api.myquran.com/v2/sholat/kota/cari/\(encodedCity)") else {
            throw PrayerProviderError.invalidURL
        }

        return url
    }

    public func scheduleURL(for date: Date, cityID: String, location: LocationContext) throws -> URL {
        let timezone = TimeZone(identifier: location.timezoneIdentifier) ?? .current
        let dateText = Self.urlDateFormatter(timezone: timezone).string(from: date)
        guard let url = URL(string: "https://api.myquran.com/v2/sholat/jadwal/\(cityID)/\(dateText)") else {
            throw PrayerProviderError.invalidURL
        }

        return url
    }

    private func cityID(for city: String) async throws -> MyQuranCity {
        let url = try searchURL(for: city)
        let (data, response) = try await dataLoader.data(from: url)
        try validateHTTPResponse(response)

        let searchResponse = try JSONDecoder().decode(MyQuranCitySearchResponse.self, from: data)
        guard searchResponse.status else {
            throw PrayerProviderError.unsupportedLocation("MyQuran could not find an Indonesian city matching \(city).")
        }

        guard let city = bestMatch(for: city, in: searchResponse.data) else {
            throw PrayerProviderError.unsupportedLocation("MyQuran did not return a usable Indonesian city.")
        }

        return city
    }

    private func bestMatch(for city: String, in cities: [MyQuranCity]) -> MyQuranCity? {
        let target = Self.normalizedCityName(city)

        return cities.max { lhs, rhs in
            score(lhs.name, target: target) < score(rhs.name, target: target)
        }
    }

    private func score(_ candidate: String, target: String) -> Int {
        let normalized = Self.normalizedCityName(candidate)

        if normalized == "KOTA \(target)" {
            return 100
        }

        if normalized == target {
            return 95
        }

        if normalized.hasSuffix(" \(target)") {
            return normalized.hasPrefix("KOTA ") ? 90 : 80
        }

        if normalized.contains(target) {
            return 60
        }

        return 0
    }

    private func validateHTTPResponse(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw PrayerProviderError.invalidResponse
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw PrayerProviderError.apiError(
                code: httpResponse.statusCode,
                status: HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)
            )
        }
    }

    static func parseSchedule(
        _ data: Data,
        requestedDate: Date,
        fallbackLocation: LocationContext,
        matchedCityName: String
    ) throws -> PrayerSchedule {
        let response: MyQuranScheduleResponse

        do {
            response = try JSONDecoder().decode(MyQuranScheduleResponse.self, from: data)
        } catch {
            throw PrayerProviderError.parsing("The MyQuran prayer-time response could not be decoded.")
        }

        guard response.status else {
            throw PrayerProviderError.invalidResponse
        }

        let timezoneIdentifier = timezoneIdentifier(for: response.data.regionName, fallback: fallbackLocation.timezoneIdentifier)
        let timezone = TimeZone(identifier: timezoneIdentifier) ?? .current
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timezone

        let scheduleDate = Self.responseDateFormatter(timezone: timezone)
            .date(from: response.data.schedule.date)
            ?? calendar.startOfDay(for: requestedDate)

        let schedule = response.data.schedule
        let prayers = try [
            prayer(.fajr, value: schedule.fajr, scheduleDate: scheduleDate, calendar: calendar),
            prayer(.sunrise, value: schedule.sunrise, scheduleDate: scheduleDate, calendar: calendar),
            prayer(.dhuhr, value: schedule.dhuhr, scheduleDate: scheduleDate, calendar: calendar),
            prayer(.asr, value: schedule.asr, scheduleDate: scheduleDate, calendar: calendar),
            prayer(.maghrib, value: schedule.maghrib, scheduleDate: scheduleDate, calendar: calendar),
            prayer(.isha, value: schedule.isha, scheduleDate: scheduleDate, calendar: calendar)
        ]

        let location = LocationContext(
            latitude: fallbackLocation.latitude,
            longitude: fallbackLocation.longitude,
            city: cleanDisplayCity(response.data.cityName.isEmpty ? matchedCityName : response.data.cityName),
            region: response.data.regionName,
            countryCode: "ID",
            timezoneIdentifier: timezoneIdentifier,
            isManual: fallbackLocation.isManual
        )

        return PrayerSchedule(
            date: calendar.startOfDay(for: scheduleDate),
            location: location,
            sourceID: providerID,
            sourceDisplayName: "MyQuran / Kemenag Bimas Islam - \(cleanDisplayCity(matchedCityName))",
            fetchedAt: Date(),
            prayers: prayers
        )
    }

    private static func prayer(
        _ name: PrayerName,
        value: String,
        scheduleDate: Date,
        calendar: Calendar
    ) throws -> PrayerTime {
        let components = value.split(separator: ":")
        guard
            components.count == 2,
            let hour = Int(components[0]),
            let minute = Int(components[1]),
            let date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: scheduleDate)
        else {
            throw PrayerProviderError.invalidTiming(prayer: name, value: value)
        }

        return PrayerTime(name: name, date: date)
    }

    private static func timezoneIdentifier(for region: String, fallback: String) -> String {
        let normalized = normalizedCityName(region)

        if ["BALI", "NUSA TENGGARA BARAT", "NUSA TENGGARA TIMUR", "SULAWESI", "GORONTALO", "KALIMANTAN SELATAN", "KALIMANTAN TIMUR", "KALIMANTAN UTARA"].contains(where: normalized.contains) {
            return "Asia/Makassar"
        }

        if ["MALUKU", "PAPUA"].contains(where: normalized.contains) {
            return "Asia/Jayapura"
        }

        // Every other province is on Western Indonesia Time. The caller's time zone is only
        // consulted when the response does not name a province.
        if !normalized.isEmpty {
            return "Asia/Jakarta"
        }

        let indonesiaTimeZones = Set(["Asia/Jakarta", "Asia/Makassar", "Asia/Jayapura"])
        if TimeZone(identifier: fallback) != nil, indonesiaTimeZones.contains(fallback) {
            return fallback
        }

        return "Asia/Jakarta"
    }

    private static func cleanDisplayCity(_ value: String) -> String {
        value
            .replacingOccurrences(of: "KOTA ", with: "")
            .replacingOccurrences(of: "KAB. ", with: "")
            .capitalized
    }

    private static func normalizedCityName(_ value: String) -> String {
        value
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "id_ID"))
            .replacingOccurrences(of: "KABUPATEN ", with: "KAB. ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
    }

    private static func urlDateFormatter(timezone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timezone
        formatter.dateFormat = "yyyy/MM/dd"
        return formatter
    }

    private static func responseDateFormatter(timezone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timezone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }
}

private struct MyQuranCitySearchResponse: Decodable {
    var status: Bool
    var data: [MyQuranCity]
}

private struct MyQuranCity: Decodable {
    var id: String
    var name: String

    enum CodingKeys: String, CodingKey {
        case id
        case name = "lokasi"
    }
}

private struct MyQuranScheduleResponse: Decodable {
    var status: Bool
    var data: MyQuranScheduleData
}

private struct MyQuranScheduleData: Decodable {
    var cityName: String
    var regionName: String
    var schedule: MyQuranSchedule

    enum CodingKeys: String, CodingKey {
        case cityName = "lokasi"
        case regionName = "daerah"
        case schedule = "jadwal"
    }
}

private struct MyQuranSchedule: Decodable {
    var fajr: String
    var sunrise: String
    var dhuhr: String
    var asr: String
    var maghrib: String
    var isha: String
    var date: String

    enum CodingKeys: String, CodingKey {
        case fajr = "subuh"
        case sunrise = "terbit"
        case dhuhr = "dzuhur"
        case asr = "ashar"
        case maghrib
        case isha = "isya"
        case date
    }
}
