import BarSalamCore
import Foundation

public struct BarSalamWidgetSnapshot: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var savedAt: Date
    public var currentSchedule: PrayerSchedule?
    public var tomorrowSchedule: PrayerSchedule?
    public var locationDisplayName: String
    public var sourceDisplayName: String
    public var isShowingCachedSchedule: Bool
    public var errorMessage: String?

    public init(
        schemaVersion: Int = Self.currentSchemaVersion,
        savedAt: Date,
        currentSchedule: PrayerSchedule? = nil,
        tomorrowSchedule: PrayerSchedule? = nil,
        locationDisplayName: String = BarSalamWidgetConstants.placeholderLocation,
        sourceDisplayName: String = BarSalamWidgetConstants.placeholderSource,
        isShowingCachedSchedule: Bool = false,
        errorMessage: String? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.savedAt = savedAt
        self.currentSchedule = currentSchedule
        self.tomorrowSchedule = tomorrowSchedule
        self.locationDisplayName = locationDisplayName
        self.sourceDisplayName = sourceDisplayName
        self.isShowingCachedSchedule = isShowingCachedSchedule
        self.errorMessage = errorMessage
    }

    public static func empty(
        savedAt: Date = Date(),
        errorMessage: String? = nil
    ) -> BarSalamWidgetSnapshot {
        BarSalamWidgetSnapshot(
            savedAt: savedAt,
            errorMessage: errorMessage
        )
    }

    public var hasScheduleData: Bool {
        currentSchedule != nil || tomorrowSchedule != nil
    }

    public var scheduleCalendar: Calendar {
        if let schedule = currentSchedule ?? tomorrowSchedule {
            return schedule.scheduleCalendar
        }

        return .current
    }

    public func isStale(
        now: Date = Date(),
        calendar: Calendar? = nil
    ) -> Bool {
        guard let currentSchedule else {
            return false
        }

        let calendar = calendar ?? currentSchedule.scheduleCalendar
        return !calendar.isDate(currentSchedule.date, inSameDayAs: now)
    }

    public func hasUsableSchedule(
        now: Date = Date(),
        calendar: Calendar? = nil
    ) -> Bool {
        let calendar = calendar ?? scheduleCalendar
        return [currentSchedule, tomorrowSchedule]
            .compactMap { $0 }
            .contains { schedule in
                calendar.isDate(schedule.date, inSameDayAs: now)
            }
    }

    public func isExpired(
        now: Date = Date(),
        calendar: Calendar? = nil
    ) -> Bool {
        !hasUsableSchedule(now: now, calendar: calendar)
    }
}
