import Foundation

public struct NotificationPreference: Codable, Equatable, Sendable {
    public var prayerName: PrayerName
    public var notifyAtTime: Bool
    public var beforeOffsetsMinutes: Set<Int>

    public init(
        prayerName: PrayerName,
        notifyAtTime: Bool = true,
        beforeOffsetsMinutes: Set<Int> = [10]
    ) {
        self.prayerName = prayerName
        self.notifyAtTime = notifyAtTime
        self.beforeOffsetsMinutes = beforeOffsetsMinutes
    }

    public static let defaults: [NotificationPreference] = PrayerName.allCases.map { name in
        NotificationPreference(
            prayerName: name,
            notifyAtTime: name.isObligatoryPrayer,
            beforeOffsetsMinutes: name.isObligatoryPrayer ? [10] : []
        )
    }
}
