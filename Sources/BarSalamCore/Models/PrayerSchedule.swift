import Foundation

public struct PrayerSchedule: Codable, Equatable, Sendable {
    public var date: Date
    public var location: LocationContext
    public var sourceID: String
    public var sourceDisplayName: String
    public var fetchedAt: Date
    public var prayers: [PrayerTime]

    public init(
        date: Date,
        location: LocationContext,
        sourceID: String,
        sourceDisplayName: String,
        fetchedAt: Date,
        prayers: [PrayerTime]
    ) {
        self.date = date
        self.location = location
        self.sourceID = sourceID
        self.sourceDisplayName = sourceDisplayName
        self.fetchedAt = fetchedAt
        self.prayers = prayers
    }

    public var orderedPrayers: [PrayerTime] {
        prayers.sorted { lhs, rhs in
            prayerSortIndex(lhs.name) < prayerSortIndex(rhs.name)
        }
    }

    public func prayer(named name: PrayerName) -> PrayerTime? {
        prayers.first { $0.name == name }
    }

    private func prayerSortIndex(_ name: PrayerName) -> Int {
        PrayerName.allCases.firstIndex(of: name) ?? Int.max
    }
}
