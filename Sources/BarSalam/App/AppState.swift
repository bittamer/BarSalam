import BarSalamCore
import Foundation

@MainActor
final class AppState: ObservableObject {
    private let settingsStore: AppSettingsStore
    private let providerRegistry: PrayerTimeProviderRegistry

    @Published var displayMode: MenuBarDisplayMode = .nextPrayer {
        didSet { settingsStore.saveDisplayMode(displayMode) }
    }

    @Published var locationMode: LocationMode = .automatic {
        didSet {
            settingsStore.saveLocationMode(locationMode)
            reloadForScheduleSettingChange()
        }
    }

    @Published var manualCity = "Jakarta" {
        didSet {
            settingsStore.saveManualCity(manualCity)
            reloadForScheduleSettingChange()
        }
    }

    @Published var manualCountryCode = "ID" {
        didSet {
            settingsStore.saveManualCountryCode(manualCountryCode)
            reloadForScheduleSettingChange()
        }
    }

    @Published var sourceSelection: PrayerSourceSelection = .automatic {
        didSet {
            settingsStore.saveSourceSelection(sourceSelection)
            reloadForScheduleSettingChange()
        }
    }

    @Published var notificationsEnabled = true {
        didSet { settingsStore.saveNotificationsEnabled(notificationsEnabled) }
    }

    @Published var currentSchedule: PrayerSchedule?
    @Published var tomorrowSchedule: PrayerSchedule?
    @Published var notificationPreferences = NotificationPreference.defaults {
        didSet { settingsStore.saveNotificationPreferences(notificationPreferences) }
    }

    @Published var isLoading = false
    @Published var errorMessage: String?

    init(
        settingsStore: AppSettingsStore = AppSettingsStore(),
        providerRegistry: PrayerTimeProviderRegistry = .live()
    ) {
        self.settingsStore = settingsStore
        self.providerRegistry = providerRegistry
        displayMode = settingsStore.loadDisplayMode()
        locationMode = settingsStore.loadLocationMode()
        manualCity = settingsStore.loadManualCity()
        manualCountryCode = settingsStore.loadManualCountryCode()
        sourceSelection = settingsStore.loadSourceSelection()
        notificationsEnabled = settingsStore.loadNotificationsEnabled()
        notificationPreferences = settingsStore.loadNotificationPreferences()
        loadMockSchedule()

        if sourceSelection != .mock {
            Task {
                await refreshSchedule()
            }
        }
    }

    var locationSummary: String {
        currentSchedule?.location.displayName ?? "Location not configured"
    }

    var sourceSummary: String {
        currentSchedule?.sourceDisplayName ?? "No source selected"
    }

    var locationModeSummary: String {
        switch locationMode {
        case .automatic:
            return "Automatic location"
        case .manual:
            return "Manual location"
        }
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
        if isLoading {
            return "Updating"
        }

        if errorMessage != nil {
            return "Needs attention"
        }

        switch displayMode {
        case .iconOnly:
            return ""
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
        Task {
            await refreshSchedule()
        }
    }

    func notificationPreference(for prayerName: PrayerName) -> NotificationPreference {
        notificationPreferences.first { $0.prayerName == prayerName }
            ?? NotificationPreference(prayerName: prayerName)
    }

    func setNotifyAtTime(_ enabled: Bool, for prayerName: PrayerName) {
        updateNotificationPreference(for: prayerName) { preference in
            preference.notifyAtTime = enabled
        }
    }

    func setTenMinuteReminder(_ enabled: Bool, for prayerName: PrayerName) {
        updateNotificationPreference(for: prayerName) { preference in
            if enabled {
                preference.beforeOffsetsMinutes.insert(10)
            } else {
                preference.beforeOffsetsMinutes.remove(10)
            }
        }
    }

    private func refreshSchedule() async {
        isLoading = true
        errorMessage = nil

        if sourceSelection == .mock {
            loadMockSchedule()
            return
        }

        do {
            let location = mockLocationContext()
            let provider = providerRegistry.provider(
                for: location,
                preferredProviderID: sourceSelection.providerID
            )
            let now = Date()
            let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now

            currentSchedule = try await provider.schedule(for: now, location: location)
            tomorrowSchedule = try await provider.schedule(for: tomorrow, location: location)
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription

            if currentSchedule == nil {
                loadMockSchedule()
                errorMessage = "Using mock schedule. \(error.localizedDescription)"
            }
        }
    }

    private func loadMockSchedule() {
        let now = Date()
        let location = mockLocationContext()
        let sourceDisplayName = mockSourceDisplayName()
        currentSchedule = PrayerScheduleFixtures.mockToday(
            now: now,
            location: location,
            sourceDisplayName: sourceDisplayName
        )
        tomorrowSchedule = PrayerScheduleFixtures.mockToday(
            now: Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now,
            location: location,
            sourceDisplayName: sourceDisplayName
        )
        errorMessage = nil
        isLoading = false
    }

    private func reloadForScheduleSettingChange() {
        if sourceSelection == .mock {
            loadMockSchedule()
        } else {
            Task {
                await refreshSchedule()
            }
        }
    }

    private func updateNotificationPreference(
        for prayerName: PrayerName,
        mutate: (inout NotificationPreference) -> Void
    ) {
        var preferences = notificationPreferences
        let index = preferences.firstIndex { $0.prayerName == prayerName }

        if let index {
            mutate(&preferences[index])
        } else {
            var preference = NotificationPreference(prayerName: prayerName)
            mutate(&preference)
            preferences.append(preference)
        }

        notificationPreferences = preferences.sorted { lhs, rhs in
            let lhsIndex = PrayerName.allCases.firstIndex(of: lhs.prayerName) ?? 0
            let rhsIndex = PrayerName.allCases.firstIndex(of: rhs.prayerName) ?? 0
            return lhsIndex < rhsIndex
        }
    }

    private func mockLocationContext() -> LocationContext {
        switch locationMode {
        case .automatic:
            return .mockJakarta
        case .manual:
            return LocationContext(
                latitude: nil,
                longitude: nil,
                city: manualCity.isEmpty ? "Manual city" : manualCity,
                region: nil,
                countryCode: manualCountryCode.isEmpty ? nil : manualCountryCode.uppercased(),
                timezoneIdentifier: TimeZone.current.identifier,
                isManual: true
            )
        }
    }

    private func mockSourceDisplayName() -> String {
        switch sourceSelection {
        case .automatic:
            return "Automatic"
        case .alAdhan:
            return "AlAdhan"
        case .mock:
            return "Mock schedule"
        }
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}
