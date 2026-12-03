import Foundation
import Testing
@testable import BarSalamCore

@Suite("Next prayer calculation")
struct NextPrayerCalculatorTests {
    @Test("Prayers follow canonical order")
    func orderedPrayersFollowCanonicalPrayerOrder() {
        let schedule = makeSchedule(prayers: [
            .isha,
            .fajr,
            .maghrib,
            .sunrise,
            .asr,
            .dhuhr
        ])

        #expect(schedule.orderedPrayers.map(\.name) == [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha])
    }

    @Test("Before Fajr returns Fajr")
    func beforeFajrReturnsFajrAsNextPrayer() {
        let schedule = makeSchedule()
        let now = date(hour: 4, minute: 30)

        let progress = NextPrayerCalculator.progress(now: now, today: schedule)

        #expect(progress.previousPrayer == nil)
        #expect(progress.nextPrayer?.name == .fajr)
        #expect(progress.countdown == TimeInterval(15 * 60))
        #expect(progress.didUseTomorrowSchedule == false)
    }

    @Test("Between prayers returns previous and next")
    func betweenPrayersReturnsPreviousAndNextPrayer() {
        let schedule = makeSchedule()
        let now = date(hour: 13, minute: 0)

        let progress = NextPrayerCalculator.progress(now: now, today: schedule)

        #expect(progress.previousPrayer?.name == .dhuhr)
        #expect(progress.nextPrayer?.name == .asr)
        #expect(progress.countdown == TimeInterval(2 * 60 * 60 + 18 * 60))
        #expect(progress.didUseTomorrowSchedule == false)
    }

    @Test("After Isha uses tomorrow when available")
    func afterIshaUsesTomorrowFajrWhenAvailable() {
        let today = makeSchedule()
        let tomorrow = makeSchedule(dayOffset: 1)
        let now = date(hour: 23, minute: 10)

        let progress = NextPrayerCalculator.progress(
            now: now,
            today: today,
            tomorrow: tomorrow
        )

        #expect(progress.previousPrayer?.name == .isha)
        #expect(progress.nextPrayer?.name == .fajr)
        #expect(progress.didUseTomorrowSchedule)
    }

    @Test("After Isha without tomorrow has no upcoming prayer")
    func afterIshaWithoutTomorrowHasNoUpcomingPrayer() {
        let schedule = makeSchedule()
        let now = date(hour: 23, minute: 10)

        let progress = NextPrayerCalculator.progress(now: now, today: schedule)

        #expect(progress.previousPrayer?.name == .isha)
        #expect(progress.nextPrayer == nil)
        #expect(progress.countdown == nil)
        #expect(progress.hasUpcomingPrayer == false)
    }

    @Test("Stale tomorrow schedule does not become next prayer")
    func staleTomorrowScheduleDoesNotBecomeNextPrayer() {
        let yesterday = makeSchedule(dayOffset: -1)
        let today = makeSchedule(dayOffset: 0)
        let now = date(hour: 20, minute: 0)

        let progress = NextPrayerCalculator.progress(
            now: now,
            today: yesterday,
            tomorrow: today
        )

        #expect(progress.nextPrayer == nil)
        #expect(progress.countdown == nil)
    }

    @Test("Default notification preferences exclude sunrise")
    func defaultNotificationPreferencesExcludeSunrise() {
        let sunrise = NotificationPreference.defaults.first { $0.prayerName == .sunrise }
        let maghrib = NotificationPreference.defaults.first { $0.prayerName == .maghrib }

        #expect(sunrise?.notifyAtTime == false)
        #expect(sunrise?.beforeOffsetsMinutes == [])
        #expect(maghrib?.notifyAtTime == true)
        #expect(maghrib?.beforeOffsetsMinutes == [10])
    }

    private func makeSchedule(
        dayOffset: Int = 0,
        prayers: [PrayerName] = PrayerName.allCases
    ) -> PrayerSchedule {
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
            prayers: prayers.map { name in
                PrayerTime(name: name, date: date(for: name, startOfDay: startOfDay))
            }
        )
    }

    private func date(for prayer: PrayerName, startOfDay: Date) -> Date {
        switch prayer {
        case .fajr:
            return calendar.date(bySettingHour: 4, minute: 45, second: 0, of: startOfDay)!
        case .sunrise:
            return calendar.date(bySettingHour: 5, minute: 58, second: 0, of: startOfDay)!
        case .dhuhr:
            return calendar.date(bySettingHour: 12, minute: 2, second: 0, of: startOfDay)!
        case .asr:
            return calendar.date(bySettingHour: 15, minute: 18, second: 0, of: startOfDay)!
        case .maghrib:
            return calendar.date(bySettingHour: 17, minute: 58, second: 0, of: startOfDay)!
        case .isha:
            return calendar.date(bySettingHour: 19, minute: 8, second: 0, of: startOfDay)!
        }
    }

    private func date(hour: Int, minute: Int) -> Date {
        let components = DateComponents(
            timeZone: calendar.timeZone,
            year: 2026,
            month: 4,
            day: 24,
            hour: hour,
            minute: minute
        )
        return calendar.date(from: components)!
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar
    }
}
