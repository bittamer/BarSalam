import Foundation

public struct PrayerNotificationEntry: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var prayerName: PrayerName
    public var kind: PrayerNotificationKind
    public var fireDate: Date
    public var title: String
    public var body: String

    public init(
        id: String,
        prayerName: PrayerName,
        kind: PrayerNotificationKind,
        fireDate: Date,
        title: String,
        body: String
    ) {
        self.id = id
        self.prayerName = prayerName
        self.kind = kind
        self.fireDate = fireDate
        self.title = title
        self.body = body
    }
}
