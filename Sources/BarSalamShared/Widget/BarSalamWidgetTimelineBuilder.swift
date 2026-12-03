import BarSalamCore
import Foundation

public struct BarSalamWidgetTimeline: Equatable, Sendable {
    public var entries: [BarSalamWidgetEntry]
    public var reloadAfter: Date

    public init(entries: [BarSalamWidgetEntry], reloadAfter: Date) {
        self.entries = entries
        self.reloadAfter = reloadAfter
    }
}

public enum BarSalamWidgetTimelineBuilder {
    public static func buildTimeline(
        from snapshot: BarSalamWidgetSnapshot,
        now: Date = Date(),
        calendar: Calendar? = nil
    ) -> BarSalamWidgetTimeline {
        let calendar = calendar ?? snapshot.scheduleCalendar
        let entryDates = timelineEntryDates(
            for: snapshot,
            now: now,
            calendar: calendar
        )
        let entries = entryDates.map { date in
            makeEntry(from: snapshot, at: date, calendar: calendar)
        }
        let reloadAfter = reloadDate(
            after: entries.last?.date ?? now,
            snapshot: snapshot,
            now: now,
            calendar: calendar
        )

        return BarSalamWidgetTimeline(entries: entries, reloadAfter: reloadAfter)
    }

    public static func makeEntry(
        from snapshot: BarSalamWidgetSnapshot,
        at date: Date,
        calendar: Calendar? = nil
    ) -> BarSalamWidgetEntry {
        let calendar = calendar ?? snapshot.scheduleCalendar
        let usableToday = scheduleForDay(
            containing: date,
            in: snapshot,
            calendar: calendar
        )
        let usableTomorrow = scheduleAfter(
            date,
            in: snapshot,
            calendar: calendar
        )
        let progress = NextPrayerCalculator.progress(
            now: date,
            today: usableToday,
            tomorrow: usableTomorrow
        )
        let isStale = snapshot.isStale(now: date, calendar: calendar)
        let isExpired = snapshot.isExpired(now: date, calendar: calendar)
        let renderState = renderState(
            for: snapshot,
            isExpired: isExpired
        )

        return BarSalamWidgetEntry(
            date: date,
            renderState: renderState,
            nextPrayer: progress.nextPrayer,
            countdownReferenceDate: progress.nextPrayer?.date,
            orderedPrayers: usableToday?.orderedPrayers ?? [],
            locationDisplayName: snapshot.locationDisplayName,
            sourceDisplayName: snapshot.sourceDisplayName,
            isShowingCachedSchedule: snapshot.isShowingCachedSchedule,
            isStale: isStale,
            isExpired: isExpired,
            errorMessage: snapshot.errorMessage,
            didUseTomorrowSchedule: progress.didUseTomorrowSchedule,
            timeZoneIdentifier: entryTimeZoneIdentifier(
                usableToday: usableToday,
                usableTomorrow: usableTomorrow,
                snapshot: snapshot
            )
        )
    }

    private static func timelineEntryDates(
        for snapshot: BarSalamWidgetSnapshot,
        now: Date,
        calendar: Calendar
    ) -> [Date] {
        var dates = [now]

        for schedule in [snapshot.currentSchedule, snapshot.tomorrowSchedule].compactMap({ $0 }) {
            dates.append(
                contentsOf: schedule.orderedPrayers
                    .map(\.date)
                    .filter { $0 > now }
            )
        }

        if let nextDay = calendar.date(
            byAdding: .day,
            value: 1,
            to: calendar.startOfDay(for: now)
        ), nextDay > now {
            dates.append(nextDay)
        }

        return uniqueSortedDates(dates)
    }

    private static func uniqueSortedDates(_ dates: [Date]) -> [Date] {
        dates
            .sorted()
            .reduce(into: [Date]()) { uniqueDates, date in
                if uniqueDates.last != date {
                    uniqueDates.append(date)
                }
            }
    }

    private static func reloadDate(
        after lastEntryDate: Date,
        snapshot: BarSalamWidgetSnapshot,
        now: Date,
        calendar: Calendar
    ) -> Date {
        let fallbackInterval: TimeInterval = snapshot.hasScheduleData ? 60 * 60 : 30 * 60
        let minimumReloadDate = now.addingTimeInterval(fallbackInterval)

        guard lastEntryDate > now else {
            return minimumReloadDate
        }

        return max(lastEntryDate.addingTimeInterval(60 * 60), minimumReloadDate)
    }

    private static func renderState(
        for snapshot: BarSalamWidgetSnapshot,
        isExpired: Bool
    ) -> BarSalamWidgetRenderState {
        if let errorMessage = snapshot.errorMessage, !errorMessage.isEmpty, !snapshot.hasScheduleData {
            return .error
        }

        if !snapshot.hasScheduleData {
            return .empty
        }

        if isExpired {
            return .stale
        }

        return .normal
    }

    private static func scheduleForDay(
        containing date: Date,
        in snapshot: BarSalamWidgetSnapshot,
        calendar: Calendar
    ) -> PrayerSchedule? {
        [snapshot.currentSchedule, snapshot.tomorrowSchedule]
            .compactMap { $0 }
            .first { schedule in
                calendar.isDate(schedule.date, inSameDayAs: date)
            }
    }

    private static func scheduleAfter(
        _ date: Date,
        in snapshot: BarSalamWidgetSnapshot,
        calendar: Calendar
    ) -> PrayerSchedule? {
        [snapshot.currentSchedule, snapshot.tomorrowSchedule]
            .compactMap { $0 }
            .filter { schedule in
                calendar.startOfDay(for: schedule.date) > calendar.startOfDay(for: date)
            }
            .sorted { lhs, rhs in
                lhs.date < rhs.date
            }
            .first
    }

    private static func entryTimeZoneIdentifier(
        usableToday: PrayerSchedule?,
        usableTomorrow: PrayerSchedule?,
        snapshot: BarSalamWidgetSnapshot
    ) -> String {
        usableToday?.location.timezoneIdentifier
            ?? usableTomorrow?.location.timezoneIdentifier
            ?? snapshot.currentSchedule?.location.timezoneIdentifier
            ?? snapshot.tomorrowSchedule?.location.timezoneIdentifier
            ?? TimeZone.current.identifier
    }
}
