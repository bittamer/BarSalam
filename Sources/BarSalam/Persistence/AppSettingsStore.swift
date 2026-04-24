import BarSalamCore
import Foundation

struct AppSettingsStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadDisplayMode() -> MenuBarDisplayMode {
        loadRawValue(forKey: Keys.displayMode, default: .nextPrayer)
    }

    func saveDisplayMode(_ mode: MenuBarDisplayMode) {
        defaults.set(mode.rawValue, forKey: Keys.displayMode)
    }

    func loadLocationMode() -> LocationMode {
        loadRawValue(forKey: Keys.locationMode, default: .automatic)
    }

    func saveLocationMode(_ mode: LocationMode) {
        defaults.set(mode.rawValue, forKey: Keys.locationMode)
    }

    func loadManualCity() -> String {
        defaults.string(forKey: Keys.manualCity) ?? "Jakarta"
    }

    func saveManualCity(_ city: String) {
        defaults.set(city, forKey: Keys.manualCity)
    }

    func loadManualCountryCode() -> String {
        defaults.string(forKey: Keys.manualCountryCode) ?? "ID"
    }

    func saveManualCountryCode(_ countryCode: String) {
        defaults.set(countryCode, forKey: Keys.manualCountryCode)
    }

    func loadSourceSelection() -> PrayerSourceSelection {
        loadRawValue(forKey: Keys.sourceSelection, default: .automatic)
    }

    func saveSourceSelection(_ sourceSelection: PrayerSourceSelection) {
        defaults.set(sourceSelection.rawValue, forKey: Keys.sourceSelection)
    }

    func loadNotificationsEnabled() -> Bool {
        if defaults.object(forKey: Keys.notificationsEnabled) == nil {
            return false
        }

        return defaults.bool(forKey: Keys.notificationsEnabled)
    }

    func saveNotificationsEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Keys.notificationsEnabled)
    }

    func loadNotificationPreferences() -> [NotificationPreference] {
        guard
            let data = defaults.data(forKey: Keys.notificationPreferences),
            let preferences = try? JSONDecoder().decode([NotificationPreference].self, from: data)
        else {
            return NotificationPreference.defaults
        }

        return preferences
    }

    func saveNotificationPreferences(_ preferences: [NotificationPreference]) {
        guard let data = try? JSONEncoder().encode(preferences) else {
            return
        }

        defaults.set(data, forKey: Keys.notificationPreferences)
    }

    private func loadRawValue<Value>(
        forKey key: String,
        default defaultValue: Value
    ) -> Value where Value: RawRepresentable, Value.RawValue == String {
        guard
            let rawValue = defaults.string(forKey: key),
            let value = Value(rawValue: rawValue)
        else {
            return defaultValue
        }

        return value
    }

    private enum Keys {
        static let displayMode = "displayMode"
        static let locationMode = "locationMode"
        static let manualCity = "manualCity"
        static let manualCountryCode = "manualCountryCode"
        static let sourceSelection = "sourceSelection"
        static let notificationsEnabled = "notificationsEnabled"
        static let notificationPreferences = "notificationPreferences"
    }
}
