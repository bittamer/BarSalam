import Foundation

enum PrayerNotificationServiceError: Error, LocalizedError {
    case permissionDenied
    case permissionRestricted

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Notification permission is denied for BarSalam."
        case .permissionRestricted:
            return "Notifications are restricted on this Mac."
        }
    }
}
