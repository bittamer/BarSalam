import BarSalamCore
import Foundation
import UserNotifications

final class UserNotificationService: PrayerNotificationManaging, @unchecked Sendable {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter) {
        self.center = center
    }

    convenience init() {
        self.init(center: .current())
    }

    func authorizationSummary() async -> String {
        let status = await authorizationStatus()

        switch status {
        case .notDetermined:
            return "Not requested"
        case .denied:
            return "Denied"
        case .authorized:
            return "Allowed"
        case .provisional:
            return "Provisional"
        case .ephemeral:
            return "Temporary"
        @unknown default:
            return "Unknown"
        }
    }

    func requestPermissionIfNeeded() async throws {
        let status = await authorizationStatus()

        switch status {
        case .notDetermined:
            let granted = try await requestAuthorization()
            if !granted {
                throw PrayerNotificationServiceError.permissionDenied
            }
        case .authorized, .provisional, .ephemeral:
            return
        case .denied:
            throw PrayerNotificationServiceError.permissionDenied
        @unknown default:
            throw PrayerNotificationServiceError.permissionRestricted
        }
    }

    func reschedule(entries: [PrayerNotificationEntry]) async throws {
        try await requestPermissionIfNeeded()
        await clearPendingPrayerNotifications()

        for entry in entries {
            try await addNotification(for: entry)
        }
    }

    func clearPendingPrayerNotifications() async {
        let identifiers = await pendingPrayerNotificationIdentifiers()
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    private func addNotification(for entry: PrayerNotificationEntry) async throws {
        let content = UNMutableNotificationContent()
        content.title = entry.title
        content.body = entry.body
        content.sound = .default

        var calendar = Calendar.current
        calendar.timeZone = .current
        var dateComponents = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: entry.fireDate
        )
        dateComponents.timeZone = calendar.timeZone

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(identifier: entry.id, content: content, trigger: trigger)

        try await add(request)
    }

    private func authorizationStatus() async -> UNAuthorizationStatus {
        await withCheckedContinuation { continuation in
            center.getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }

    private func pendingPrayerNotificationIdentifiers() async -> [String] {
        await withCheckedContinuation { continuation in
            center.getPendingNotificationRequests { requests in
                let identifiers = requests
                    .map(\.identifier)
                    .filter { $0.hasPrefix(PrayerNotificationScheduleGenerator.identifierPrefix) }
                continuation.resume(returning: identifiers)
            }
        }
    }

    private func requestAuthorization() async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            center.requestAuthorization(options: [.alert, .sound]) { granted, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                continuation.resume(returning: granted)
            }
        }
    }

    private func add(_ request: UNNotificationRequest) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            center.add(request) { error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                continuation.resume(returning: ())
            }
        }
    }
}
