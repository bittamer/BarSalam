import Foundation

public protocol PrayerTimeProvider: Sendable {
    var id: String { get }
    var displayName: String { get }
    var supportedCountries: [String] { get }

    func schedule(
        for date: Date,
        location: LocationContext
    ) async throws -> PrayerSchedule
}
