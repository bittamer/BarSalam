import BarSalamCore
import BarSalamShared
import Combine
import Foundation

@MainActor
final class AppState: ObservableObject {
    private let settingsStore: AppSettingsStore
    private let locationProvider: LocationProviding
    private let refreshCoordinator: PrayerRefreshCoordinator
    private let scheduleCache: PrayerScheduleCache
    private let notificationManager: PrayerNotificationManaging
    private let launchAtLoginManager: LaunchAtLoginManaging
    private let widgetSnapshotStore: BarSalamWidgetSnapshotStore?
    private let widgetTimelineReloader: any WidgetTimelineReloading
    private var lifecycleObserver: AppLifecycleObserver?
    private var lastResolvedAutomaticLocation: LocationContext?
    private var menuBarRefreshTimer: Timer?
    private var scheduleRefreshGeneration = 0
    let menuBarNeedsUpdate = PassthroughSubject<Void, Never>()

    @Published var displayMode: MenuBarDisplayMode = .nextPrayer {
        didSet {
            settingsStore.saveDisplayMode(displayMode)
            menuBarNow = Date()
            menuBarNeedsUpdate.send()
        }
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
        }
    }

    @Published var manualCountryCode = "ID" {
        didSet {
            settingsStore.saveManualCountryCode(manualCountryCode)
        }
    }

    @Published var sourceSelection: PrayerSourceSelection = .automatic {
        didSet {
            settingsStore.saveSourceSelection(sourceSelection)
            reloadForScheduleSettingChange()
        }
    }

    @Published var notificationsEnabled = true {
        didSet {
            settingsStore.saveNotificationsEnabled(notificationsEnabled)
            Task {
                await rescheduleNotifications()
            }
        }
    }

    @Published var currentSchedule: PrayerSchedule? {
        didSet {
            menuBarNeedsUpdate.send()
        }
    }
    @Published var tomorrowSchedule: PrayerSchedule? {
        didSet {
            menuBarNeedsUpdate.send()
        }
    }
    @Published var notificationPreferences = NotificationPreference.defaults {
        didSet {
            settingsStore.saveNotificationPreferences(notificationPreferences)
            Task {
                await rescheduleNotifications()
            }
        }
    }

    @Published var isLoading = false {
        didSet {
            menuBarNeedsUpdate.send()
        }
    }
    @Published var errorMessage: String? {
        didSet {
            menuBarNeedsUpdate.send()
        }
    }
    @Published var isShowingCachedSchedule = false
    @Published var cacheMessage: String?
    @Published var notificationPermissionSummary = "Not checked"
    @Published var notificationScheduleSummary = "Reminders are off"
    @Published var launchAtLoginEnabled = false {
        didSet {
            updateLaunchAtLogin()
        }
    }
    @Published var launchAtLoginSummary = "Off"
    @Published var lifecycleSummary = "Monitoring wake and day changes"
    @Published private var menuBarNow = Date() {
        didSet {
            menuBarNeedsUpdate.send()
        }
    }

    init(
        settingsStore: AppSettingsStore = AppSettingsStore(),
        providerRegistry: PrayerTimeProviderRegistry = .live(),
        locationProvider: LocationProviding = CoreLocationService(),
        scheduleCache: PrayerScheduleCache = PrayerScheduleCache(),
        notificationManager: PrayerNotificationManaging = AppRuntimeEnvironment.isRunningFromAppBundle
            ? UserNotificationService()
            : UnavailableNotificationService(),
        launchAtLoginManager: LaunchAtLoginManaging = AppRuntimeEnvironment.isRunningFromAppBundle
            ? LaunchAtLoginManager()
            : UnavailableLaunchAtLoginManager(),
        widgetSnapshotStore: BarSalamWidgetSnapshotStore? = try? BarSalamWidgetSnapshotStore(),
        widgetTimelineReloader: any WidgetTimelineReloading = WidgetReloadService()
    ) {
        self.settingsStore = settingsStore
        self.locationProvider = locationProvider
        self.refreshCoordinator = PrayerRefreshCoordinator(
            providerRegistry: providerRegistry,
            locationProvider: locationProvider
        )
        self.scheduleCache = scheduleCache
        self.notificationManager = notificationManager
        self.launchAtLoginManager = launchAtLoginManager
        self.widgetSnapshotStore = widgetSnapshotStore
        self.widgetTimelineReloader = widgetTimelineReloader
        displayMode = settingsStore.loadDisplayMode()
        locationMode = settingsStore.loadLocationMode()
        manualCity = settingsStore.loadManualCity()
        manualCountryCode = settingsStore.loadManualCountryCode()
        sourceSelection = settingsStore.loadSourceSelection()
        notificationsEnabled = settingsStore.loadNotificationsEnabled()
        notificationPreferences = settingsStore.loadNotificationPreferences()
        launchAtLoginEnabled = launchAtLoginManager.isEnabled
        launchAtLoginSummary = launchAtLoginManager.statusDescription

        if !loadCachedScheduleIfAvailable() && sourceSelection == .mock {
            loadMockSchedule(location: fallbackLocationContext())
        }

        Task {
            await performInitialRefreshAfterLaunch()
            await refreshNotificationStatus()
            await rescheduleNotifications()
        }

        lifecycleObserver = AppLifecycleObserver { [weak self] in
            self?.handleLifecycleRefreshNeeded()
        }
        lifecycleObserver?.start()

        startMenuBarRefreshTimer()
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
            return "Automatic location (\(locationProvider.authorizationStatusDescription))"
        case .manual:
            return "Manual location"
        }
    }

    var locationPermissionSummary: String {
        locationProvider.authorizationStatusDescription
    }

    var lastUpdated: Date? {
        currentSchedule?.fetchedAt
    }

    var cacheSummary: String? {
        cacheMessage
    }

    var progress: PrayerProgress {
        progress(at: Date())
    }

    func progress(at now: Date) -> PrayerProgress {
        NextPrayerCalculator.progress(
            now: now,
            today: scheduleForDay(containing: now) ?? currentSchedule,
            tomorrow: scheduleAfter(now)
        )
    }

    var todaysPrayerTimes: [PrayerTimeDisplay] {
        guard let currentSchedule = scheduleForDay(containing: Date()) ?? currentSchedule else {
            return []
        }

        let progress = progress
        let formatter = Self.timeFormatter(timeZoneIdentifier: currentSchedule.location.timezoneIdentifier)
        return currentSchedule.orderedPrayers.map { prayer in
            PrayerTimeDisplay(
                name: prayer.name.displayName,
                time: formatter.string(from: prayer.date),
                isNext: progress.nextPrayer?.name == prayer.name && !progress.didUseTomorrowSchedule
            )
        }
    }

    var nextPrayer: PrayerTime? {
        progress.nextPrayer
    }

    var nextPrayerTimeText: String? {
        let progress = progress
        guard let nextPrayer = progress.nextPrayer else {
            return nil
        }

        return timeText(
            for: nextPrayer.date,
            schedule: schedule(for: progress)
        )
    }

    var menuBarTitle: String {
        menuBarTitle(at: menuBarNow)
    }

    var compactMenuBarTitle: String {
        compactMenuBarTitle(at: menuBarNow)
    }

    func menuBarTitle(at now: Date) -> String {
        switch displayMode {
        case .iconOnly:
            return ""
        case .nextPrayer:
            if isLoading {
                return "Updating"
            }

            if errorMessage != nil {
                return "Needs attention"
            }

            let progress = progress(at: now)
            guard let nextPrayer = progress.nextPrayer else {
                return "BarSalam"
            }

            return "\(nextPrayer.name.displayName) \(timeText(for: nextPrayer.date, schedule: schedule(for: progress)))"
        case .countdown:
            if isLoading {
                return "Updating"
            }

            if errorMessage != nil {
                return "Needs attention"
            }

            let progress = progress(at: now)
            guard let nextPrayer = progress.nextPrayer else {
                return "BarSalam"
            }

            return "\(nextPrayer.name.displayName) \(countdownText(at: now))"
        }
    }

    func compactMenuBarTitle(at now: Date) -> String {
        switch displayMode {
        case .iconOnly:
            return "☾"
        case .nextPrayer:
            if isLoading {
                return "☾ …"
            }

            if errorMessage != nil {
                return "☾ !"
            }

            let progress = progress(at: now)
            guard let nextPrayer = progress.nextPrayer else {
                return "☾ --:--"
            }

            return "☾ \(nextPrayer.name.shortDisplayName) \(timeText(for: nextPrayer.date, schedule: schedule(for: progress)))"
        case .countdown:
            if isLoading {
                return "☾ …"
            }

            if errorMessage != nil {
                return "☾ !"
            }

            guard let nextPrayer = progress(at: now).nextPrayer else {
                return "☾ --"
            }

            return "☾ \(nextPrayer.name.shortDisplayName) \(compactCountdownText(at: now))"
        }
    }

    var countdownText: String {
        countdownText(at: Date())
    }

    func countdownText(at now: Date) -> String {
        guard let countdown = progress(at: now).countdown else {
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

    private func compactCountdownText(at now: Date) -> String {
        guard let countdown = progress(at: now).countdown else {
            return "--"
        }

        let totalMinutes = max(0, Int(countdown.rounded(.up) / 60))
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 {
            return "\(hours)h\(minutes)"
        }

        return "\(minutes)m"
    }

    func refresh() {
        scheduleRefresh()
    }

    func refreshLocation() {
        scheduleRefresh()
    }

    func refreshNotificationStatus() async {
        notificationPermissionSummary = await notificationManager.authorizationSummary()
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

    private func updateLaunchAtLogin() {
        do {
            try launchAtLoginManager.setEnabled(launchAtLoginEnabled)
            launchAtLoginSummary = launchAtLoginManager.statusDescription
        } catch {
            launchAtLoginSummary = error.localizedDescription
        }
    }

    private func startMenuBarRefreshTimer() {
        menuBarRefreshTimer?.invalidate()
        menuBarRefreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.menuBarNow = Date()
            }
        }
    }

    private func handleLifecycleRefreshNeeded() {
        lifecycleSummary = "Refreshing after wake or day change"
        refresh()
    }

    private func performInitialRefreshAfterLaunch() async {
        try? await Task.sleep(nanoseconds: 500_000_000)

        if sourceSelection != .mock || locationMode == .automatic {
            await refreshSchedule()
        }
    }

    private func refreshSchedule() async {
        let refreshGeneration = beginScheduleRefresh()
        isLoading = true
        errorMessage = nil

        do {
            let result = try await refreshCoordinator.refresh(
                locationMode: locationMode,
                manualLocation: manualLocationContext(),
                sourceSelection: sourceSelection
            )

            guard shouldApplyScheduleRefresh(refreshGeneration) else {
                return
            }

            currentSchedule = result.currentSchedule
            tomorrowSchedule = result.tomorrowSchedule
            isLoading = false
            isShowingCachedSchedule = false
            cacheMessage = nil

            if locationMode == .automatic {
                lastResolvedAutomaticLocation = result.resolvedLocation
            }

            do {
                try scheduleCache.save(
                    currentSchedule: result.currentSchedule,
                    tomorrowSchedule: result.tomorrowSchedule,
                    sourceSelection: sourceSelection,
                    locationMode: locationMode
                )
            } catch {
                cacheMessage = "Unable to update local cache."
            }

            publishWidgetSnapshot()
            await rescheduleNotifications()
        } catch {
            guard shouldApplyScheduleRefresh(refreshGeneration) else {
                return
            }

            isLoading = false
            errorMessage = error.localizedDescription

            if currentSchedule != nil {
                cacheMessage = isShowingCachedSchedule ? cacheMessage : "Showing last successful schedule."
                publishWidgetSnapshot()
                await rescheduleNotifications()
                lifecycleSummary = "Monitoring wake and day changes"
                return
            }

            if loadCachedScheduleIfAvailable(publishWidgetSnapshot: false) {
                errorMessage = "Refresh failed. \(error.localizedDescription)"
                publishWidgetSnapshot()
                await rescheduleNotifications()
                lifecycleSummary = "Monitoring wake and day changes"
                return
            }

            loadMockSchedule(
                location: fallbackLocationContext(),
                errorMessage: "Refresh failed. \(error.localizedDescription)",
                cacheMessage: "Using temporary mock schedule."
            )
            await rescheduleNotifications()
        }

        lifecycleSummary = "Monitoring wake and day changes"
    }

    private func loadCachedScheduleIfAvailable(publishWidgetSnapshot shouldPublishWidgetSnapshot: Bool = true) -> Bool {
        guard let snapshot = scheduleCache.load() else {
            return false
        }

        currentSchedule = snapshot.currentSchedule
        tomorrowSchedule = snapshot.tomorrowSchedule
        isShowingCachedSchedule = true
        cacheMessage = cacheMessage(for: snapshot)
        lastResolvedAutomaticLocation = snapshot.currentSchedule.location.isManual ? nil : snapshot.currentSchedule.location

        if shouldPublishWidgetSnapshot {
            publishWidgetSnapshot()
        }

        return true
    }

    private func rescheduleNotifications() async {
        if !notificationsEnabled {
            await notificationManager.clearPendingPrayerNotifications()
            notificationScheduleSummary = "Reminders are off"
            await refreshNotificationStatus()
            return
        }

        let schedules = [currentSchedule, tomorrowSchedule].compactMap { $0 }
        let entries = PrayerNotificationScheduleGenerator.entries(
            schedules: schedules,
            preferences: notificationPreferences,
            notificationsEnabled: notificationsEnabled
        )

        do {
            try await notificationManager.reschedule(entries: entries)
            notificationScheduleSummary = entries.isEmpty
                ? "No upcoming reminders"
                : "\(entries.count) reminders scheduled"
            await refreshNotificationStatus()
        } catch {
            notificationScheduleSummary = error.localizedDescription
            await refreshNotificationStatus()
        }
    }

    private func cacheMessage(for snapshot: PrayerScheduleCacheSnapshot) -> String {
        if snapshot.isStale() {
            let formatter = Self.dateFormatter(timeZoneIdentifier: snapshot.currentSchedule.location.timezoneIdentifier)
            return "Showing cached data from \(formatter.string(from: snapshot.currentSchedule.date))."
        }

        return "Showing cached data."
    }

    private func loadMockSchedule(
        location: LocationContext? = nil,
        errorMessage: String? = nil,
        cacheMessage: String? = nil
    ) {
        let now = Date()
        let location = location ?? fallbackLocationContext()
        let sourceDisplayName = mockSourceDisplayName()
        currentSchedule = PrayerScheduleFixtures.mockToday(
            now: now,
            location: location,
            sourceDisplayName: sourceDisplayName
        )
        tomorrowSchedule = PrayerScheduleFixtures.mockToday(
            now: nextLocalDay(after: now, location: location),
            location: location,
            sourceDisplayName: sourceDisplayName
        )
        self.errorMessage = errorMessage
        isShowingCachedSchedule = false
        self.cacheMessage = cacheMessage
        isLoading = false

        try? scheduleCache.save(
            currentSchedule: currentSchedule ?? PrayerScheduleFixtures.mockToday(
                now: now,
                location: location,
                sourceDisplayName: sourceDisplayName
            ),
            tomorrowSchedule: tomorrowSchedule,
            sourceSelection: sourceSelection,
            locationMode: locationMode
        )

        publishWidgetSnapshot(savedAt: now)

        Task {
            await rescheduleNotifications()
        }
    }

    private func publishWidgetSnapshot(savedAt: Date = Date()) {
        guard let widgetSnapshotStore else {
            return
        }

        let snapshot = AppWidgetSnapshotBuilder.makeSnapshot(
            savedAt: savedAt,
            source: AppWidgetSnapshotSource(
                currentSchedule: currentSchedule,
                tomorrowSchedule: tomorrowSchedule,
                isShowingCachedSchedule: isShowingCachedSchedule,
                errorMessage: errorMessage
            )
        )

        do {
            try widgetSnapshotStore.save(snapshot)
            widgetTimelineReloader.reloadBarSalamTimelines()
        } catch {
            // Widget publishing is best-effort; the menu bar app remains authoritative.
        }
    }

    private func reloadForScheduleSettingChange() {
        scheduleRefresh()
    }

    private func scheduleRefresh() {
        Task {
            await refreshSchedule()
        }
    }

    private func beginScheduleRefresh() -> Int {
        scheduleRefreshGeneration += 1
        return scheduleRefreshGeneration
    }

    private func shouldApplyScheduleRefresh(_ generation: Int) -> Bool {
        generation == scheduleRefreshGeneration && !Task.isCancelled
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

    private func fallbackLocationContext() -> LocationContext {
        switch locationMode {
        case .automatic:
            return lastResolvedAutomaticLocation ?? .mockJakarta
        case .manual:
            return manualLocationContext()
        }
    }

    private func manualLocationContext() -> LocationContext {
        let countryCode = manualCountryCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        return LocationContext(
            latitude: nil,
            longitude: nil,
            city: manualCity.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Manual city" : manualCity,
            region: nil,
            countryCode: countryCode.isEmpty ? nil : countryCode,
            timezoneIdentifier: Self.defaultManualTimeZoneIdentifier(countryCode: countryCode),
            isManual: true
        )
    }

    private func schedule(for progress: PrayerProgress) -> PrayerSchedule? {
        guard let nextPrayer = progress.nextPrayer else {
            return currentSchedule ?? tomorrowSchedule
        }

        if let matchingSchedule = [currentSchedule, tomorrowSchedule]
            .compactMap({ $0 })
            .first(where: { schedule in
                schedule.orderedPrayers.contains(nextPrayer)
            })
        {
            return matchingSchedule
        }

        if progress.didUseTomorrowSchedule {
            return tomorrowSchedule ?? currentSchedule
        }

        return currentSchedule ?? tomorrowSchedule
    }

    private func scheduleForDay(containing date: Date) -> PrayerSchedule? {
        [currentSchedule, tomorrowSchedule]
            .compactMap { $0 }
            .first { schedule in
                schedule.scheduleCalendar.isDate(schedule.date, inSameDayAs: date)
            }
    }

    private func scheduleAfter(_ date: Date) -> PrayerSchedule? {
        [currentSchedule, tomorrowSchedule]
            .compactMap { $0 }
            .filter { schedule in
                let calendar = schedule.scheduleCalendar
                return calendar.startOfDay(for: schedule.date) > calendar.startOfDay(for: date)
            }
            .sorted { lhs, rhs in
                lhs.date < rhs.date
            }
            .first
    }

    private func timeText(for date: Date, schedule: PrayerSchedule?) -> String {
        let timeZoneIdentifier = schedule?.location.timezoneIdentifier
            ?? currentSchedule?.location.timezoneIdentifier
            ?? tomorrowSchedule?.location.timezoneIdentifier
            ?? TimeZone.current.identifier

        return Self.timeFormatter(timeZoneIdentifier: timeZoneIdentifier).string(from: date)
    }

    private func nextLocalDay(after date: Date, location: LocationContext) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: location.timezoneIdentifier) ?? .current

        return calendar.date(
            byAdding: .day,
            value: 1,
            to: calendar.startOfDay(for: date)
        ) ?? date.addingTimeInterval(24 * 60 * 60)
    }

    private func mockSourceDisplayName() -> String {
        switch sourceSelection {
        case .automatic:
            return "Automatic"
        case .indonesiaMyQuran:
            return "Indonesia: MyQuran / Kemenag"
        case .japanMuslimWorldLeague:
            return "Japan: MWL"
        case .alAdhan:
            return "AlAdhan"
        case .mock:
            return "Mock schedule"
        }
    }

    private static func timeFormatter(timeZoneIdentifier: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .current
        formatter.dateFormat = "HH:mm"
        return formatter
    }

    private static func dateFormatter(timeZoneIdentifier: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .current
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }

    private static func defaultManualTimeZoneIdentifier(countryCode: String) -> String {
        switch countryCode {
        case "ID":
            return "Asia/Jakarta"
        case "JP":
            return "Asia/Tokyo"
        case "US":
            return "America/New_York"
        case "GB":
            return "Europe/London"
        default:
            return TimeZone.current.identifier
        }
    }
}

private extension PrayerName {
    var shortDisplayName: String {
        switch self {
        case .fajr:
            return "F"
        case .sunrise:
            return "S"
        case .dhuhr:
            return "D"
        case .asr:
            return "A"
        case .maghrib:
            return "M"
        case .isha:
            return "I"
        }
    }
}
