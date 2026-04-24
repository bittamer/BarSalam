import Foundation

public enum PrayerNotificationKind: Codable, Equatable, Hashable, Sendable {
    case atTime
    case before(minutes: Int)

    public var identifierComponent: String {
        switch self {
        case .atTime:
            return "at-time"
        case .before(let minutes):
            return "minus-\(minutes)"
        }
    }
}
