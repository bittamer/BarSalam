import Foundation

@MainActor
final class AppState: ObservableObject {
    @Published var displayMode: MenuBarDisplayMode = .nextPrayer
    @Published var locationSummary = "Location not configured"
    @Published var sourceSummary = "Mock schedule"
    @Published var lastUpdated = Date()
    @Published var todaysPrayerTimes: [PrayerTimeDisplay] = PrayerTimeDisplay.mockToday()

    var nextPrayer: PrayerTimeDisplay? {
        todaysPrayerTimes.first { $0.isNext }
    }

    var menuBarTitle: String {
        switch displayMode {
        case .iconOnly:
            return "BarSalam"
        case .nextPrayer:
            guard let nextPrayer else {
                return "BarSalam"
            }

            return "\(nextPrayer.name) \(nextPrayer.time)"
        case .countdown:
            guard let nextPrayer else {
                return "BarSalam"
            }

            return "\(nextPrayer.name) soon"
        }
    }
}
