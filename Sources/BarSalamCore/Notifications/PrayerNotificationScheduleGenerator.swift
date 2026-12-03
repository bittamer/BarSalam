import Foundation

public enum PrayerNotificationScheduleGenerator {
    public static let identifierPrefix = "prayer."

    public static func entries(
        now: Date = Date(),
        schedules: [PrayerSchedule],
        preferences: [NotificationPreference],
        notificationsEnabled: Bool,
        locale: Locale = .autoupdatingCurrent
    ) -> [PrayerNotificationEntry] {
        guard notificationsEnabled else {
            return []
        }

        let preferencesByPrayer = Dictionary(uniqueKeysWithValues: preferences.map { ($0.prayerName, $0) })

        return schedules
            .flatMap { schedule in
                entries(
                    now: now,
                    schedule: schedule,
                    preferencesByPrayer: preferencesByPrayer,
                    locale: locale
                )
            }
            .sorted { $0.fireDate < $1.fireDate }
    }

    private static func entries(
        now: Date,
        schedule: PrayerSchedule,
        preferencesByPrayer: [PrayerName: NotificationPreference],
        locale: Locale
    ) -> [PrayerNotificationEntry] {
        schedule.orderedPrayers.flatMap { prayer -> [PrayerNotificationEntry] in
            guard let preference = preferencesByPrayer[prayer.name] else {
                return []
            }

            var entries: [PrayerNotificationEntry] = []

            if preference.notifyAtTime, prayer.date > now {
                entries.append(
                    entry(
                        prayer: prayer,
                        kind: .atTime,
                        fireDate: prayer.date,
                        schedule: schedule,
                        locale: locale
                    )
                )
            }

            for minutes in preference.beforeOffsetsMinutes.sorted() {
                guard minutes > 0 else {
                    continue
                }

                let fireDate = prayer.date.addingTimeInterval(TimeInterval(-minutes * 60))

                guard fireDate > now else {
                    continue
                }

                entries.append(
                    entry(
                        prayer: prayer,
                        kind: .before(minutes: minutes),
                        fireDate: fireDate,
                        schedule: schedule,
                        locale: locale
                    )
                )
            }

            return entries
        }
    }

    private static func entry(
        prayer: PrayerTime,
        kind: PrayerNotificationKind,
        fireDate: Date,
        schedule: PrayerSchedule,
        locale: Locale
    ) -> PrayerNotificationEntry {
        let timeText = PrayerTimeFormatter.timeText(
            for: prayer.date,
            timeZoneIdentifier: schedule.location.timezoneIdentifier,
            locale: locale
        )

        switch kind {
        case .atTime:
            return PrayerNotificationEntry(
                id: identifier(for: prayer, kind: kind, schedule: schedule),
                prayerName: prayer.name,
                kind: kind,
                fireDate: fireDate,
                title: "Time for \(prayer.name.displayName)",
                body: "\(prayer.name.displayName) is at \(timeText)."
            )
        case .before(let minutes):
            return PrayerNotificationEntry(
                id: identifier(for: prayer, kind: kind, schedule: schedule),
                prayerName: prayer.name,
                kind: kind,
                fireDate: fireDate,
                title: "\(prayer.name.displayName) in \(minutes) minutes",
                body: "\(prayer.name.displayName) is at \(timeText)."
            )
        }
    }

    private static func identifier(
        for prayer: PrayerTime,
        kind: PrayerNotificationKind,
        schedule: PrayerSchedule
    ) -> String {
        let dateText = identifierDateFormatter(timezoneIdentifier: schedule.location.timezoneIdentifier)
            .string(from: prayer.date)
        return "\(identifierPrefix)\(prayer.name.rawValue).\(dateText).\(kind.identifierComponent)"
    }

    private static func identifierDateFormatter(timezoneIdentifier: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: timezoneIdentifier) ?? .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }
}
