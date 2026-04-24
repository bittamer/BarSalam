import Foundation

public struct LocationContext: Codable, Equatable, Sendable {
    public var latitude: Double?
    public var longitude: Double?
    public var city: String?
    public var region: String?
    public var countryCode: String?
    public var timezoneIdentifier: String
    public var isManual: Bool

    public init(
        latitude: Double? = nil,
        longitude: Double? = nil,
        city: String? = nil,
        region: String? = nil,
        countryCode: String? = nil,
        timezoneIdentifier: String,
        isManual: Bool
    ) {
        self.latitude = latitude
        self.longitude = longitude
        self.city = city
        self.region = region
        self.countryCode = countryCode
        self.timezoneIdentifier = timezoneIdentifier
        self.isManual = isManual
    }

    public var displayName: String {
        let locationParts = [city, region, countryCode].compactMap { part -> String? in
            guard let part, !part.isEmpty else {
                return nil
            }

            return part
        }

        if !locationParts.isEmpty {
            return locationParts.joined(separator: ", ")
        }

        if let latitude, let longitude {
            return String(format: "%.4f, %.4f", latitude, longitude)
        }

        return "Location not configured"
    }

    public static let mockJakarta = LocationContext(
        latitude: -6.2088,
        longitude: 106.8456,
        city: "Jakarta",
        region: "DKI Jakarta",
        countryCode: "ID",
        timezoneIdentifier: "Asia/Jakarta",
        isManual: true
    )
}
