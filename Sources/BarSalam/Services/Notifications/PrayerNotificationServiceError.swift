import Foundation

enum PrayerNotificationServiceError: Error, LocalizedError {
    case permissionDenied
    case permissionRestricted
    case unavailableOutsideAppBundle

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Notification permission is denied for BarSalam."
        case .permissionRestricted:
            return "Notifications are restricted on this Mac."
        case .unavailableOutsideAppBundle:
            return "Notifications are only available from the packaged app."
        }
    }
}
