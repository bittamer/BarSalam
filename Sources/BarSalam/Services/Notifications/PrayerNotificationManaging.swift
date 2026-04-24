import BarSalamCore
import Foundation

protocol PrayerNotificationManaging: Sendable {
    func authorizationSummary() async -> String
    func requestPermissionIfNeeded() async throws
    func reschedule(entries: [PrayerNotificationEntry]) async throws
    func clearPendingPrayerNotifications() async
}
