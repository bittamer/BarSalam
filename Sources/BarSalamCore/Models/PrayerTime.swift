import Foundation

public struct PrayerTime: Codable, Equatable, Identifiable, Sendable {
    public var name: PrayerName
    public var date: Date

    public init(name: PrayerName, date: Date) {
        self.name = name
        self.date = date
    }

    public var id: PrayerName { name }
}
