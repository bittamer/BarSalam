import Foundation

public enum PrayerTimeFormatter {
    /// Formats a prayer time in the schedule location's time zone, using the
    /// locale's short time style so the system 12-hour/24-hour setting applies.
    public static func timeText(
        for date: Date,
        timeZoneIdentifier: String,
        locale: Locale = .autoupdatingCurrent
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .current
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
