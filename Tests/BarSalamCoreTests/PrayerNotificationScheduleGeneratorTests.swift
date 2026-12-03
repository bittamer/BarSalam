import Foundation
import Testing
@testable import BarSalamCore

@Suite("Prayer notification schedule generation")
struct PrayerNotificationScheduleGeneratorTests {
    @Test("Generates before and at-time entries for enabled prayers")
    func generatesBeforeAndAtTimeEntries() {
        let schedule = makeSchedule()
        let now = date(hour: 17, minute: 30)

        let entries = PrayerNotificationScheduleGenerator.entries(
            now: now,
            schedules: [schedule],
            preferences: [
                NotificationPreference(
                    prayerName: .maghrib,
                    notifyAtTime: true,
                    beforeOffsetsMinutes: [10]
                )
            ],
            notificationsEnabled: true
        )

        #expect(entries.map(\.id) == [
            "prayer.maghrib.2026-04-24.minus-10",
            "prayer.maghrib.2026-04-24.at-time"
        ])
        #expect(entries.map(\.title) == [
            "Maghrib in 10 minutes",
            "Time for Maghrib"
        ])
    }

    @Test("Notification body uses the schedule time zone and the locale hour cycle")
    func notificationBodyUsesScheduleTimeZoneAndLocaleHourCycle() {
        let preferences = [NotificationPreference(prayerName: .maghrib, notifyAtTime: true, beforeOffsetsMinutes: [])]

        let twentyFourHour = PrayerNotificationScheduleGenerator.entries(
            now: date(hour: 17, minute: 30),
            schedules: [makeSchedule()],
            preferences: preferences,
            notificationsEnabled: true,
            locale: Locale(identifier: "en_GB")
        )
        let twelveHour = PrayerNotificationScheduleGenerator.entries(
            now: date(hour: 17, minute: 30),
            schedules: [makeSchedule()],
            preferences: preferences,
            notificationsEnabled: true,
            locale: Locale(identifier: "en_US")
        )

        #expect(twentyFourHour.map(\.body) == ["Maghrib is at 17:58."])
        #expect(twelveHour.first?.body.hasPrefix("Maghrib is at 5:58") == true)
        #expect(twelveHour.first?.body.hasSuffix("PM.") == true)
    }

    @Test("Skips notification fire times that already passed")
    func skipsPastNotificationFireTimes() {
        let schedule = makeSchedule()
        let now = date(hour: 17, minute: 50)

        let entries = PrayerNotificationScheduleGenerator.entries(
            now: now,
            schedules: [schedule],
            preferences: [
                NotificationPreference(
                    prayerName: .maghrib,
                    notifyAtTime: true,
                    beforeOffsetsMinutes: [10]
                )
            ],
            notificationsEnabled: true
        )

        #expect(entries.map(\.id) == [
            "prayer.maghrib.2026-04-24.at-time"
        ])
    }

    @Test("Includes tomorrow schedule after today's prayers")
    func includesTomorrowScheduleAfterTodayPrayers() {
        let today = makeSchedule()
        let tomorrow = makeSchedule(dayOffset: 1)
        let now = date(hour: 23, minute: 0)

        let entries = PrayerNotificationScheduleGenerator.entries(
            now: now,
            schedules: [today, tomorrow],
            preferences: [
                NotificationPreference(
                    prayerName: .fajr,
                    notifyAtTime: true,
                    beforeOffsetsMinutes: [10]
                )
            ],
            notificationsEnabled: true
        )

        #expect(entries.map(\.id) == [
            "prayer.fajr.2026-04-25.minus-10",
            "prayer.fajr.2026-04-25.at-time"
        ])
    }

    @Test("Default preferences do not schedule sunrise")
    func defaultPreferencesDoNotScheduleSunrise() {
        let schedule = makeSchedule()
        let now = date(hour: 4, minute: 0)

        let entries = PrayerNotificationScheduleGenerator.entries(
            now: now,
            schedules: [schedule],
            preferences: NotificationPreference.defaults,
            notificationsEnabled: true
        )

        #expect(entries.contains { $0.prayerName == .sunrise } == false)
    }

    @Test("Disabled notifications generate no entries")
    func disabledNotificationsGenerateNoEntries() {
        let entries = PrayerNotificationScheduleGenerator.entries(
            now: date(hour: 4, minute: 0),
            schedules: [makeSchedule()],
            preferences: NotificationPreference.defaults,
            notificationsEnabled: false
        )

        #expect(entries.isEmpty)
    }

    private func makeSchedule(dayOffset: Int = 0) -> PrayerSchedule {
        let startOfDay = calendar.date(
            byAdding: .day,
            value: dayOffset,
            to: calendar.startOfDay(for: date(hour: 12, minute: 0))
        )!

        return PrayerSchedule(
            date: startOfDay,
            location: .mockJakarta,
            sourceID: "test",
            sourceDisplayName: "Test",
            fetchedAt: startOfDay,
            prayers: [
                PrayerTime(name: .fajr, date: calendar.date(bySettingHour: 4, minute: 45, second: 0, of: startOfDay)!),
                PrayerTime(name: .sunrise, date: calendar.date(bySettingHour: 5, minute: 58, second: 0, of: startOfDay)!),
                PrayerTime(name: .dhuhr, date: calendar.date(bySettingHour: 12, minute: 2, second: 0, of: startOfDay)!),
                PrayerTime(name: .asr, date: calendar.date(bySettingHour: 15, minute: 18, second: 0, of: startOfDay)!),
                PrayerTime(name: .maghrib, date: calendar.date(bySettingHour: 17, minute: 58, second: 0, of: startOfDay)!),
                PrayerTime(name: .isha, date: calendar.date(bySettingHour: 19, minute: 8, second: 0, of: startOfDay)!)
            ]
        )
    }

    private func date(hour: Int, minute: Int) -> Date {
        calendar.date(
            from: DateComponents(
                timeZone: calendar.timeZone,
                year: 2026,
                month: 4,
                day: 24,
                hour: hour,
                minute: minute
            )
        )!
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }
}
