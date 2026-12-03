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

    @Test("Entry carries schedule time zone")
    func entryCarriesScheduleTimeZone() {
        let currentSchedule = timelineSchedule(dayOffset: 0, timeZoneIdentifier: "Asia/Tokyo")
        let snapshot = timelineSnapshot(currentSchedule: currentSchedule)
        let now = timelineDate(hour: 4, minute: 30)

        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: now
        )

        #expect(entry.timeZoneIdentifier == "Asia/Tokyo")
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

private func timelineSchedule(dayOffset: Int, timeZoneIdentifier: String = "Asia/Jakarta") -> PrayerSchedule {
    let calendar = makeTimelineCalendar(timeZoneIdentifier)
    let startOfDay = calendar.date(
        byAdding: .day,
        value: dayOffset,
        to: calendar.startOfDay(for: timelineDate(hour: 12, minute: 0, timeZoneIdentifier: timeZoneIdentifier))
    )!

    return PrayerSchedule(
        date: startOfDay,
        location: LocationContext(
            city: timeZoneIdentifier == "Asia/Tokyo" ? "Tokyo" : "Jakarta",
            countryCode: timeZoneIdentifier == "Asia/Tokyo" ? "JP" : "ID",
            timezoneIdentifier: timeZoneIdentifier,
            isManual: true
        ),
        sourceID: "test",
        sourceDisplayName: "Test",
        fetchedAt: startOfDay,
        prayers: PrayerName.allCases.map { name in
            PrayerTime(name: name, date: timelinePrayerDate(for: name, startOfDay: startOfDay, calendar: calendar))
        }
    )
}

private func timelinePrayerDate(for prayer: PrayerName, startOfDay: Date, calendar: Calendar = timelineCalendar) -> Date {
    switch prayer {
    case .fajr:
        return calendar.date(bySettingHour: 4, minute: 45, second: 0, of: startOfDay)!
    case .sunrise:
        return calendar.date(bySettingHour: 5, minute: 58, second: 0, of: startOfDay)!
    case .dhuhr:
        return calendar.date(bySettingHour: 12, minute: 2, second: 0, of: startOfDay)!
    case .asr:
        return calendar.date(bySettingHour: 15, minute: 18, second: 0, of: startOfDay)!
    case .maghrib:
        return calendar.date(bySettingHour: 17, minute: 58, second: 0, of: startOfDay)!
    case .isha:
        return calendar.date(bySettingHour: 19, minute: 8, second: 0, of: startOfDay)!
    }
}

private func timelineDate(hour: Int, minute: Int, timeZoneIdentifier: String = "Asia/Jakarta") -> Date {
    makeTimelineCalendar(timeZoneIdentifier).date(
        from: DateComponents(
            timeZone: makeTimelineCalendar(timeZoneIdentifier).timeZone,
            year: 2026,
            month: 4,
            day: 24,
            hour: hour,
            minute: minute
        )
    )!
}

private var timelineCalendar: Calendar {
    makeTimelineCalendar("Asia/Jakarta")
}

private func makeTimelineCalendar(_ timeZoneIdentifier: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: timeZoneIdentifier)!
    return calendar
}
