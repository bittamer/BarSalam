import BarSalamCore
import Foundation

@MainActor
protocol PrayerNotificationManaging {
    func authorizationSummary() async -> String
    func requestPermissionIfNeeded() async throws
    func reschedule(entries: [PrayerNotificationEntry]) async throws
    func clearPendingPrayerNotifications() async
}
