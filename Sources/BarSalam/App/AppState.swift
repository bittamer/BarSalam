import BarSalamCore
import Foundation

@MainActor
final class AppState: ObservableObject {
    @Published var displayMode: MenuBarDisplayMode = .nextPrayer
    @Published var currentSchedule: PrayerSchedule?
    @Published var tomorrowSchedule: PrayerSchedule?
    @Published var notificationPreferences = NotificationPreference.defaults
    @Published var isLoading = false
    @Published var errorMessage: String?

    init() {
        loadMockSchedule()
    }

    var locationSummary: String {
        currentSchedule?.location.displayName ?? "Location not configured"
    }

    var sourceSummary: String {
        currentSchedule?.sourceDisplayName ?? "No source selected"
    }

    var lastUpdated: Date? {
        currentSchedule?.fetchedAt
    }

    var progress: PrayerProgress {
        NextPrayerCalculator.progress(
            now: Date(),
            today: currentSchedule,
            tomorrow: tomorrowSchedule
        )
    }

    var todaysPrayerTimes: [PrayerTimeDisplay] {
        guard let currentSchedule else {
            return []
        }

        let progress = progress
        return currentSchedule.orderedPrayers.map { prayer in
            PrayerTimeDisplay(
                name: prayer.name.displayName,
                time: Self.timeFormatter.string(from: prayer.date),
                isNext: progress.nextPrayer?.name == prayer.name && !progress.didUseTomorrowSchedule
            )
        }
    }

    var nextPrayer: PrayerTime? {
        progress.nextPrayer
    }

    var menuBarTitle: String {
        switch displayMode {
        case .iconOnly:
            return "BarSalam"
        case .nextPrayer:
            guard let nextPrayer else {
                return "BarSalam"
            }

            return "\(nextPrayer.name.displayName) \(Self.timeFormatter.string(from: nextPrayer.date))"
        case .countdown:
            guard let nextPrayer else {
                return "BarSalam"
            }

            return "\(nextPrayer.name.displayName) \(countdownText)"
        }
    }

    var countdownText: String {
        guard let countdown = progress.countdown else {
            return "soon"
        }

        let totalMinutes = max(0, Int(countdown.rounded(.up) / 60))
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 {
            return "in \(hours)h \(minutes)m"
        }

        return "in \(minutes)m"
    }

    func refresh() {
        loadMockSchedule()
    }

    private func loadMockSchedule() {
        let now = Date()
        currentSchedule = PrayerScheduleFixtures.mockToday(now: now)
        tomorrowSchedule = PrayerScheduleFixtures.mockToday(
            now: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now
        )
        errorMessage = nil
        isLoading = false
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}
