import Foundation

struct PrayerTimeDisplay: Identifiable, Equatable {
    var name: String
    var time: String
    var isNext: Bool

    var id: String { name }
}
