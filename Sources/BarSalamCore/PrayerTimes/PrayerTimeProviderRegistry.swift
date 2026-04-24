import Foundation

public struct PrayerTimeProviderRegistry: Sendable {
    public var providers: [any PrayerTimeProvider]
    public var fallbackProviderID: String

    public init(
        providers: [any PrayerTimeProvider],
        fallbackProviderID: String = AlAdhanProvider.providerID
    ) {
        self.providers = providers
        self.fallbackProviderID = fallbackProviderID
    }

    public static func live() -> PrayerTimeProviderRegistry {
        PrayerTimeProviderRegistry(
            providers: [
                MyQuranIndonesiaProvider(),
                JapanMuslimWorldLeagueProvider(),
                AlAdhanProvider()
            ]
        )
    }

    public func provider(matching providerID: String) -> (any PrayerTimeProvider)? {
        providers.first { $0.id == providerID }
    }

    public func provider(
        for location: LocationContext,
        preferredProviderID: String? = nil
    ) -> any PrayerTimeProvider {
        if let preferredProviderID, let provider = provider(matching: preferredProviderID) {
            return provider
        }

        if
            let countryCode = location.countryCode?.uppercased(),
            let countryProvider = providers.first(where: { provider in
                provider.supportedCountries.map { $0.uppercased() }.contains(countryCode)
            })
        {
            return countryProvider
        }

        if let fallbackProvider = provider(matching: fallbackProviderID) {
            return fallbackProvider
        }

        return providers[0]
    }
}
