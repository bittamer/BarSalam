import BarSalamCore
import Foundation

final class UnavailableNotificationService: PrayerNotificationManaging, @unchecked Sendable {
    func authorizationSummary() async -> String {
        "Unavailable outside app bundle"
    }

    func requestPermissionIfNeeded() async throws {
        throw PrayerNotificationServiceError.unavailableOutsideAppBundle
    }

    func reschedule(entries: [PrayerNotificationEntry]) async throws {
        throw PrayerNotificationServiceError.unavailableOutsideAppBundle
    }

    func clearPendingPrayerNotifications() async {
    }
}
