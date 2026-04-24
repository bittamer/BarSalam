import Foundation

struct PrayerTimeDisplay: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var time: String
    var isNext: Bool

    static func mockToday() -> [PrayerTimeDisplay] {
        [
            PrayerTimeDisplay(name: "Fajr", time: "04:45", isNext: false),
            PrayerTimeDisplay(name: "Sunrise", time: "05:58", isNext: false),
            PrayerTimeDisplay(name: "Dhuhr", time: "12:02", isNext: false),
            PrayerTimeDisplay(name: "Asr", time: "15:18", isNext: false),
            PrayerTimeDisplay(name: "Maghrib", time: "17:58", isNext: true),
            PrayerTimeDisplay(name: "Isha", time: "19:08", isNext: false)
        ]
    }
}
