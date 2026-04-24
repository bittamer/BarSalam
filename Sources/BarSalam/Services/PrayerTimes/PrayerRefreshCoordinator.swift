import BarSalamCore
import Foundation

struct PrayerRefreshResult {
    var currentSchedule: PrayerSchedule
    var tomorrowSchedule: PrayerSchedule?
    var resolvedLocation: LocationContext
}

@MainActor
final class PrayerRefreshCoordinator {
    private let providerRegistry: PrayerTimeProviderRegistry
    private let locationProvider: LocationProviding

    init(
        providerRegistry: PrayerTimeProviderRegistry,
        locationProvider: LocationProviding
    ) {
        self.providerRegistry = providerRegistry
        self.locationProvider = locationProvider
    }

    func refresh(
        now: Date = Date(),
        locationMode: LocationMode,
        manualLocation: LocationContext,
        sourceSelection: PrayerSourceSelection
    ) async throws -> PrayerRefreshResult {
        let location = try await resolveLocation(
            locationMode: locationMode,
            manualLocation: manualLocation
        )
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now

        if sourceSelection == .mock {
            return PrayerRefreshResult(
                currentSchedule: PrayerScheduleFixtures.mockToday(
                    now: now,
                    location: location,
                    sourceDisplayName: sourceDisplayName(for: sourceSelection)
                ),
                tomorrowSchedule: PrayerScheduleFixtures.mockToday(
                    now: tomorrow,
                    location: location,
                    sourceDisplayName: sourceDisplayName(for: sourceSelection)
                ),
                resolvedLocation: location
            )
        }

        let provider = providerRegistry.provider(
            for: location,
            preferredProviderID: sourceSelection.providerID
        )

        return PrayerRefreshResult(
            currentSchedule: try await provider.schedule(for: now, location: location),
            tomorrowSchedule: try await provider.schedule(for: tomorrow, location: location),
            resolvedLocation: location
        )
    }

    private func resolveLocation(
        locationMode: LocationMode,
        manualLocation: LocationContext
    ) async throws -> LocationContext {
        switch locationMode {
        case .automatic:
            return try await locationProvider.currentLocation()
        case .manual:
            return manualLocation
        }
    }

    private func sourceDisplayName(for sourceSelection: PrayerSourceSelection) -> String {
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
}
