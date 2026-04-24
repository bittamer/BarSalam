import Foundation

public struct AlAdhanProvider: PrayerTimeProvider {
    public static let providerID = "aladhan"

    public let id = providerID
    public let displayName = "AlAdhan"
    public let supportedCountries: [String] = []

    private let dataLoader: any HTTPDataLoading
    private let method: Int?

    public init(
        dataLoader: any HTTPDataLoading = URLSession.shared,
        method: Int? = nil
    ) {
        self.dataLoader = dataLoader
        self.method = method
    }

    public func schedule(
        for date: Date,
        location: LocationContext
    ) async throws -> PrayerSchedule {
        let url = try timingsURL(for: date, location: location)
        let (data, response) = try await dataLoader.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw PrayerProviderError.invalidResponse
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            throw PrayerProviderError.apiError(
                code: httpResponse.statusCode,
                status: HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)
            )
        }

        return try Self.parseSchedule(data, requestedDate: date, fallbackLocation: location)
    }

    public func timingsURL(for date: Date, location: LocationContext) throws -> URL {
        let timezone = TimeZone(identifier: location.timezoneIdentifier) ?? .current
        let dateText = Self.dateFormatter(timezone: timezone).string(from: date)
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.aladhan.com"

        if let latitude = location.latitude, let longitude = location.longitude {
            components.path = "/v1/timings/\(dateText)"
            components.queryItems = [
                URLQueryItem(name: "latitude", value: String(latitude)),
                URLQueryItem(name: "longitude", value: String(longitude))
            ]
        } else if let address = location.addressQuery {
            components.path = "/v1/timingsByAddress/\(dateText)"
            components.queryItems = [
                URLQueryItem(name: "address", value: address)
            ]
        } else {
            throw PrayerProviderError.unsupportedLocation("AlAdhan requires coordinates or a city/country address.")
        }

        if let method {
            components.queryItems?.append(URLQueryItem(name: "method", value: String(method)))
        }

        guard let url = components.url else {
            throw PrayerProviderError.invalidURL
        }

        return url
    }

    static func parseSchedule(
        _ data: Data,
        requestedDate: Date,
        fallbackLocation: LocationContext
    ) throws -> PrayerSchedule {
        let response: AlAdhanTimingsResponse

        do {
            response = try JSONDecoder().decode(AlAdhanTimingsResponse.self, from: data)
        } catch {
            throw PrayerProviderError.parsing("The AlAdhan response could not be decoded.")
        }

        guard response.code == 200 else {
            throw PrayerProviderError.apiError(code: response.code, status: response.status)
        }

        let timezoneIdentifier = response.data.meta.timezone ?? fallbackLocation.timezoneIdentifier
        let timezone = TimeZone(identifier: timezoneIdentifier) ?? TimeZone(identifier: fallbackLocation.timezoneIdentifier) ?? .current
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timezone

        let scheduleDate = response.data.date.gregorian.date
            .flatMap { Self.dateFormatter(timezone: timezone).date(from: $0) }
            ?? calendar.startOfDay(for: requestedDate)

        let prayers = try PrayerName.allCases.map { prayerName in
            try PrayerTime(
                name: prayerName,
                date: parsePrayerDate(
                    prayerName: prayerName,
                    timings: response.data.timings,
                    scheduleDate: scheduleDate,
                    calendar: calendar
                )
            )
        }

        let location = LocationContext(
            latitude: fallbackLocation.latitude,
            longitude: fallbackLocation.longitude,
            city: fallbackLocation.city,
            region: fallbackLocation.region,
            countryCode: fallbackLocation.countryCode,
            timezoneIdentifier: timezoneIdentifier,
            isManual: fallbackLocation.isManual
        )

        let methodName = response.data.meta.method?.name
        let sourceDisplayName = methodName.map { "AlAdhan - \($0)" } ?? "AlAdhan"

        return PrayerSchedule(
            date: calendar.startOfDay(for: scheduleDate),
            location: location,
            sourceID: providerID,
            sourceDisplayName: sourceDisplayName,
            fetchedAt: Date(),
            prayers: prayers
        )
    }

    private static func parsePrayerDate(
        prayerName: PrayerName,
        timings: AlAdhanTimings,
        scheduleDate: Date,
        calendar: Calendar
    ) throws -> Date {
        guard let rawTiming = timings.value(for: prayerName) else {
            throw PrayerProviderError.missingTiming(prayerName)
        }

        guard let hourMinute = rawTiming.firstHourMinute else {
            throw PrayerProviderError.invalidTiming(prayer: prayerName, value: rawTiming)
        }

        let components = hourMinute.split(separator: ":")
        guard
            components.count == 2,
            let hour = Int(components[0]),
            let minute = Int(components[1]),
            let date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: scheduleDate)
        else {
            throw PrayerProviderError.invalidTiming(prayer: prayerName, value: rawTiming)
        }

        return date
    }

    private static func dateFormatter(timezone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timezone
        formatter.dateFormat = "dd-MM-yyyy"
        return formatter
    }
}

private struct AlAdhanTimingsResponse: Decodable {
    var code: Int
    var status: String
    var data: AlAdhanTimingsData
}

private struct AlAdhanTimingsData: Decodable {
    var timings: AlAdhanTimings
    var date: AlAdhanDate
    var meta: AlAdhanMeta
}

private struct AlAdhanDate: Decodable {
    var gregorian: AlAdhanGregorianDate
}

private struct AlAdhanGregorianDate: Decodable {
    var date: String?
}

private struct AlAdhanMeta: Decodable {
    var timezone: String?
    var method: AlAdhanMethod?
}

private struct AlAdhanMethod: Decodable {
    var name: String?
}

private struct AlAdhanTimings: Decodable {
    var fajr: String?
    var sunrise: String?
    var dhuhr: String?
    var asr: String?
    var maghrib: String?
    var isha: String?

    enum CodingKeys: String, CodingKey {
        case fajr = "Fajr"
        case sunrise = "Sunrise"
        case dhuhr = "Dhuhr"
        case asr = "Asr"
        case maghrib = "Maghrib"
        case isha = "Isha"
    }

    func value(for prayerName: PrayerName) -> String? {
        switch prayerName {
        case .fajr:
            return fajr
        case .sunrise:
            return sunrise
        case .dhuhr:
            return dhuhr
        case .asr:
            return asr
        case .maghrib:
            return maghrib
        case .isha:
            return isha
        }
    }
}

private extension LocationContext {
    var addressQuery: String? {
        let parts = [city, region, countryCode].compactMap { value -> String? in
            guard let value, !value.isEmpty else {
                return nil
            }

            return value
        }

        guard !parts.isEmpty else {
            return nil
        }

        return parts.joined(separator: ", ")
    }
}

private extension String {
    var firstHourMinute: String? {
        let pattern = #"(\d{1,2}):(\d{2})"#
        guard
            let regex = try? NSRegularExpression(pattern: pattern),
            let match = regex.firstMatch(in: self, range: NSRange(startIndex..., in: self)),
            let range = Range(match.range, in: self)
        else {
            return nil
        }

        return String(self[range])
    }
}
