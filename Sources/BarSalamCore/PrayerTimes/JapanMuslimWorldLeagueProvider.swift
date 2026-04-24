import Foundation

public struct JapanMuslimWorldLeagueProvider: PrayerTimeProvider {
    public static let providerID = "japan_mwl"

    public let id = providerID
    public let displayName = "Japan Muslim World League"
    public let supportedCountries = ["JP"]

    private let alAdhanProvider: AlAdhanProvider

    public init(dataLoader: any HTTPDataLoading = URLSession.shared) {
        alAdhanProvider = AlAdhanProvider(dataLoader: dataLoader, method: 3)
    }

    public func schedule(
        for date: Date,
        location: LocationContext
    ) async throws -> PrayerSchedule {
        guard location.countryCode?.uppercased() == "JP" else {
            throw PrayerProviderError.unsupportedLocation("Japan Muslim World League only supports Japanese locations.")
        }

        var schedule = try await alAdhanProvider.schedule(for: date, location: location)
        schedule.sourceID = id
        schedule.sourceDisplayName = "AlAdhan - Muslim World League (Japan preset)"
        return schedule
    }
}
