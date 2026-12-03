import Foundation
import Testing
@testable import BarSalamCore

@Suite("Prayer time formatting")
struct PrayerTimeFormatterTests {
    @Test("Uses the schedule time zone rather than the system time zone")
    func usesScheduleTimeZone() {
        let maghrib = date(hour: 17, minute: 58, timeZoneIdentifier: "Asia/Jakarta")
        let locale = Locale(identifier: "en_GB")

        #expect(PrayerTimeFormatter.timeText(for: maghrib, timeZoneIdentifier: "Asia/Jakarta", locale: locale) == "17:58")
        #expect(PrayerTimeFormatter.timeText(for: maghrib, timeZoneIdentifier: "Asia/Tokyo", locale: locale) == "19:58")
    }

    @Test("Follows the locale hour cycle")
    func followsLocaleHourCycle() {
        let maghrib = date(hour: 17, minute: 58, timeZoneIdentifier: "Asia/Jakarta")

        let twelveHour = PrayerTimeFormatter.timeText(
            for: maghrib,
            timeZoneIdentifier: "Asia/Jakarta",
            locale: Locale(identifier: "en_US")
        )
        let twentyFourHour = PrayerTimeFormatter.timeText(
            for: maghrib,
            timeZoneIdentifier: "Asia/Jakarta",
            locale: Locale(identifier: "id_ID")
        )

        #expect(twelveHour.hasPrefix("5:58"))
        #expect(twelveHour.hasSuffix("PM"))
        #expect(twentyFourHour == "17.58")
    }

    private func date(hour: Int, minute: Int, timeZoneIdentifier: String) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneIdentifier)!
        return calendar.date(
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
}
