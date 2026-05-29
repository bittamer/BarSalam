import BarSalamCore
import Foundation
import Testing
@testable import BarSalamShared

@Suite("BarSalam widget timeline builder")
struct BarSalamWidgetTimelineBuilderTests {
    @Test("Before Fajr returns normal entry with Fajr as next prayer")
    func beforeFajrReturnsNormalEntryWithFajrAsNextPrayer() {
        let currentSchedule = timelineSchedule(dayOffset: 0)
        let snapshot = timelineSnapshot(currentSchedule: currentSchedule)
        let now = timelineDate(hour: 4, minute: 30)

        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: now,
            calendar: timelineCalendar
        )

        #expect(entry.renderState == .normal)
        #expect(entry.nextPrayer?.name == .fajr)
        #expect(entry.countdownReferenceDate == timelineDate(hour: 4, minute: 45))
        #expect(entry.orderedPrayers.map(\.name) == PrayerName.allCases)
    }

    @Test("Between prayers returns next prayer and monotonic timeline dates")
    func betweenPrayersReturnsNextPrayerAndMonotonicTimelineDates() {
        let currentSchedule = timelineSchedule(dayOffset: 0)
        let snapshot = timelineSnapshot(currentSchedule: currentSchedule)
        let now = timelineDate(hour: 13, minute: 0)

        let timeline = BarSalamWidgetTimelineBuilder.buildTimeline(
            from: snapshot,
            now: now,
            calendar: timelineCalendar
        )

        #expect(timeline.entries.first?.nextPrayer?.name == .asr)
        #expect(timeline.entries.map(\.date) == timeline.entries.map(\.date).sorted())
        #expect(Set(timeline.entries.map(\.date)).count == timeline.entries.count)
        #expect(timeline.reloadAfter > timeline.entries.last!.date)
    }

    @Test("Entries match NextPrayerCalculator across prayer segments")
    func entriesMatchNextPrayerCalculatorAcrossPrayerSegments() {
        let currentSchedule = timelineSchedule(dayOffset: 0)
        let tomorrowSchedule = timelineSchedule(dayOffset: 1)
        let snapshot = timelineSnapshot(
            currentSchedule: currentSchedule,
            tomorrowSchedule: tomorrowSchedule
        )
        let segmentDates = [
            timelineDate(hour: 5, minute: 0),
            timelineDate(hour: 6, minute: 30),
            timelineDate(hour: 12, minute: 30),
            timelineDate(hour: 16, minute: 0),
            timelineDate(hour: 18, minute: 30),
            timelineDate(hour: 20, minute: 0)
        ]

        for now in segmentDates {
            let expectedProgress = NextPrayerCalculator.progress(
                now: now,
                today: currentSchedule,
                tomorrow: tomorrowSchedule
            )
            let entry = BarSalamWidgetTimelineBuilder.makeEntry(
                from: snapshot,
                at: now,
                calendar: timelineCalendar
            )

            #expect(entry.nextPrayer == expectedProgress.nextPrayer)
            #expect(entry.countdownReferenceDate == expectedProgress.nextPrayer?.date)
            #expect(entry.didUseTomorrowSchedule == expectedProgress.didUseTomorrowSchedule)
        }
    }

    @Test("After Isha uses tomorrow schedule when available")
    func afterIshaUsesTomorrowScheduleWhenAvailable() {
        let currentSchedule = timelineSchedule(dayOffset: 0)
        let tomorrowSchedule = timelineSchedule(dayOffset: 1)
        let snapshot = timelineSnapshot(
            currentSchedule: currentSchedule,
            tomorrowSchedule: tomorrowSchedule
        )
        let now = timelineDate(hour: 23, minute: 10)

        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: now,
            calendar: timelineCalendar
        )

        #expect(entry.renderState == .normal)
        #expect(entry.nextPrayer?.name == .fajr)
        #expect(entry.didUseTomorrowSchedule)
    }

    @Test("After Isha without tomorrow has no upcoming prayer")
    func afterIshaWithoutTomorrowHasNoUpcomingPrayer() {
        let currentSchedule = timelineSchedule(dayOffset: 0)
        let snapshot = timelineSnapshot(currentSchedule: currentSchedule)
        let now = timelineDate(hour: 23, minute: 10)

        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: now,
            calendar: timelineCalendar
        )

        #expect(entry.renderState == .normal)
        #expect(entry.nextPrayer == nil)
        #expect(entry.countdownReferenceDate == nil)
    }

    @Test("Stale schedule without usable day renders stale")
    func staleScheduleWithoutUsableDayRendersStale() {
        let yesterdaySchedule = timelineSchedule(dayOffset: -1)
        let snapshot = timelineSnapshot(currentSchedule: yesterdaySchedule)
        let now = timelineDate(hour: 8, minute: 0)

        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: now,
            calendar: timelineCalendar
        )

        #expect(entry.renderState == .stale)
        #expect(entry.isStale)
        #expect(entry.isExpired)
    }

    @Test("Stale current schedule can use tomorrow schedule after day rollover")
    func staleCurrentScheduleCanUseTomorrowScheduleAfterDayRollover() {
        let yesterdaySchedule = timelineSchedule(dayOffset: -1)
        let todaySchedule = timelineSchedule(dayOffset: 0)
        let snapshot = timelineSnapshot(
            currentSchedule: yesterdaySchedule,
            tomorrowSchedule: todaySchedule
        )
        let now = timelineDate(hour: 8, minute: 0)

        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: now,
            calendar: timelineCalendar
        )

        #expect(entry.renderState == .normal)
        #expect(entry.isStale)
        #expect(entry.isExpired == false)
        #expect(entry.orderedPrayers.map(\.name) == PrayerName.allCases)
    }

    @Test("No schedule renders empty state")
    func noScheduleRendersEmptyState() {
        let now = timelineDate(hour: 8, minute: 0)
        let snapshot = BarSalamWidgetSnapshot.empty(savedAt: now)

        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: now,
            calendar: timelineCalendar
        )

        #expect(entry.renderState == .empty)
        #expect(entry.nextPrayer == nil)
        #expect(entry.orderedPrayers.isEmpty)
    }

    @Test("Error without schedule renders error state")
    func errorWithoutScheduleRendersErrorState() {
        let now = timelineDate(hour: 8, minute: 0)
        let snapshot = BarSalamWidgetSnapshot.empty(
            savedAt: now,
            errorMessage: "Widget data unavailable"
        )

        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: now,
            calendar: timelineCalendar
        )

        #expect(entry.renderState == .error)
        #expect(entry.errorMessage == "Widget data unavailable")
    }
}

private func timelineSnapshot(
    currentSchedule: PrayerSchedule?,
    tomorrowSchedule: PrayerSchedule? = nil,
    errorMessage: String? = nil
) -> BarSalamWidgetSnapshot {
    BarSalamWidgetSnapshotFactory.makeSnapshot(
        savedAt: timelineDate(hour: 1, minute: 0),
        currentSchedule: currentSchedule,
        tomorrowSchedule: tomorrowSchedule,
        isShowingCachedSchedule: false,
        errorMessage: errorMessage
    )
}

private func timelineSchedule(dayOffset: Int) -> PrayerSchedule {
    let startOfDay = timelineCalendar.date(
        byAdding: .day,
        value: dayOffset,
        to: timelineCalendar.startOfDay(for: timelineDate(hour: 12, minute: 0))
    )!

    return PrayerSchedule(
        date: startOfDay,
        location: .mockJakarta,
        sourceID: "test",
        sourceDisplayName: "Test",
        fetchedAt: startOfDay,
        prayers: PrayerName.allCases.map { name in
            PrayerTime(name: name, date: timelinePrayerDate(for: name, startOfDay: startOfDay))
        }
    )
}

private func timelinePrayerDate(for prayer: PrayerName, startOfDay: Date) -> Date {
    switch prayer {
    case .fajr:
        return timelineCalendar.date(bySettingHour: 4, minute: 45, second: 0, of: startOfDay)!
    case .sunrise:
        return timelineCalendar.date(bySettingHour: 5, minute: 58, second: 0, of: startOfDay)!
    case .dhuhr:
        return timelineCalendar.date(bySettingHour: 12, minute: 2, second: 0, of: startOfDay)!
    case .asr:
        return timelineCalendar.date(bySettingHour: 15, minute: 18, second: 0, of: startOfDay)!
    case .maghrib:
        return timelineCalendar.date(bySettingHour: 17, minute: 58, second: 0, of: startOfDay)!
    case .isha:
        return timelineCalendar.date(bySettingHour: 19, minute: 8, second: 0, of: startOfDay)!
    }
}

private func timelineDate(hour: Int, minute: Int) -> Date {
    timelineCalendar.date(
        from: DateComponents(
            timeZone: timelineCalendar.timeZone,
            year: 2026,
            month: 4,
            day: 24,
            hour: hour,
            minute: minute
        )
    )!
}

private var timelineCalendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
    return calendar
}
