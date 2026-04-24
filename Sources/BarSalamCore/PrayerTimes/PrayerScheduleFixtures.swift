import Foundation

public enum PrayerScheduleFixtures {
    public static func mockToday(
        calendar: Calendar = Calendar(identifier: .gregorian),
        now: Date = Date(),
        location: LocationContext = .mockJakarta,
        sourceDisplayName: String = "Mock schedule"
    ) -> PrayerSchedule {
        var calendar = calendar
        calendar.timeZone = TimeZone(identifier: location.timezoneIdentifier) ?? .current

        let startOfDay = calendar.startOfDay(for: now)

        return PrayerSchedule(
            date: startOfDay,
            location: location,
            sourceID: "mock",
            sourceDisplayName: sourceDisplayName,
            fetchedAt: now,
            prayers: [
                prayer(.fajr, hour: 4, minute: 45, startOfDay: startOfDay, calendar: calendar),
                prayer(.sunrise, hour: 5, minute: 58, startOfDay: startOfDay, calendar: calendar),
                prayer(.dhuhr, hour: 12, minute: 2, startOfDay: startOfDay, calendar: calendar),
                prayer(.asr, hour: 15, minute: 18, startOfDay: startOfDay, calendar: calendar),
                prayer(.maghrib, hour: 17, minute: 58, startOfDay: startOfDay, calendar: calendar),
                prayer(.isha, hour: 19, minute: 8, startOfDay: startOfDay, calendar: calendar)
            ]
        )
    }

    private static func prayer(
        _ name: PrayerName,
        hour: Int,
        minute: Int,
        startOfDay: Date,
        calendar: Calendar
    ) -> PrayerTime {
        let date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: startOfDay) ?? startOfDay
        return PrayerTime(name: name, date: date)
    }
}
