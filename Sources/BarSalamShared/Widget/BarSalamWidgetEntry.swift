import BarSalamCore
import Foundation

public enum BarSalamWidgetRenderState: String, Codable, Equatable, Sendable {
    case placeholder
    case empty
    case normal
    case stale
    case error
}

public struct BarSalamWidgetEntry: Codable, Equatable, Sendable {
    public var date: Date
    public var renderState: BarSalamWidgetRenderState
    public var nextPrayer: PrayerTime?
    public var countdownReferenceDate: Date?
    public var orderedPrayers: [PrayerTime]
    public var locationDisplayName: String
    public var sourceDisplayName: String
    public var isShowingCachedSchedule: Bool
    public var isStale: Bool
    public var isExpired: Bool
    public var errorMessage: String?
    public var didUseTomorrowSchedule: Bool
    public var timeZoneIdentifier: String

    public init(
        date: Date,
        renderState: BarSalamWidgetRenderState,
        nextPrayer: PrayerTime? = nil,
        countdownReferenceDate: Date? = nil,
        orderedPrayers: [PrayerTime] = [],
        locationDisplayName: String = BarSalamWidgetConstants.placeholderLocation,
        sourceDisplayName: String = BarSalamWidgetConstants.placeholderSource,
        isShowingCachedSchedule: Bool = false,
        isStale: Bool = false,
        isExpired: Bool = false,
        errorMessage: String? = nil,
        didUseTomorrowSchedule: Bool = false,
        timeZoneIdentifier: String = TimeZone.current.identifier
    ) {
        self.date = date
        self.renderState = renderState
        self.nextPrayer = nextPrayer
        self.countdownReferenceDate = countdownReferenceDate
        self.orderedPrayers = orderedPrayers
        self.locationDisplayName = locationDisplayName
        self.sourceDisplayName = sourceDisplayName
        self.isShowingCachedSchedule = isShowingCachedSchedule
        self.isStale = isStale
        self.isExpired = isExpired
        self.errorMessage = errorMessage
        self.didUseTomorrowSchedule = didUseTomorrowSchedule
        self.timeZoneIdentifier = timeZoneIdentifier
    }

    public static func placeholder(date: Date = Date()) -> BarSalamWidgetEntry {
        BarSalamWidgetEntry(
            date: date,
            renderState: .placeholder
        )
    }
}
