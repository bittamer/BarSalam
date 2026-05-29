import BarSalamCore
import BarSalamShared
import Foundation
import Testing
@testable import BarSalam

@Suite("App widget snapshot builder")
struct AppWidgetSnapshotBuilderTests {
    @Test("Successful refresh state produces a normal snapshot")
    func successfulRefreshStateProducesNormalSnapshot() {
        let savedAt = appSnapshotDate(hour: 8, minute: 0)
        let currentSchedule = appSnapshotSchedule(dayOffset: 0, sourceDisplayName: "Japan: MWL")
        let tomorrowSchedule = appSnapshotSchedule(dayOffset: 1, sourceDisplayName: "Japan: MWL")

        let snapshot = AppWidgetSnapshotBuilder.makeSnapshot(
            savedAt: savedAt,
            source: AppWidgetSnapshotSource(
                currentSchedule: currentSchedule,
                tomorrowSchedule: tomorrowSchedule,
                isShowingCachedSchedule: false,
                errorMessage: nil
            )
        )
        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: savedAt,
            calendar: appSnapshotCalendar
        )

        #expect(snapshot.savedAt == savedAt)
        #expect(snapshot.currentSchedule == currentSchedule)
        #expect(snapshot.tomorrowSchedule == tomorrowSchedule)
        #expect(snapshot.locationDisplayName == "Jakarta, DKI Jakarta, ID")
        #expect(snapshot.sourceDisplayName == "Japan: MWL")
        #expect(snapshot.isShowingCachedSchedule == false)
        #expect(snapshot.errorMessage == nil)
        #expect(entry.renderState == .normal)
    }

    @Test("Cached state produces a cached snapshot")
    func cachedStateProducesCachedSnapshot() {
        let savedAt = appSnapshotDate(hour: 9, minute: 0)
        let currentSchedule = appSnapshotSchedule(dayOffset: 0, sourceDisplayName: "Cached Source")

        let snapshot = AppWidgetSnapshotBuilder.makeSnapshot(
            savedAt: savedAt,
            source: AppWidgetSnapshotSource(
                currentSchedule: currentSchedule,
                tomorrowSchedule: nil,
                isShowingCachedSchedule: true,
                errorMessage: nil
            )
        )
        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: savedAt,
            calendar: appSnapshotCalendar
        )

        #expect(snapshot.isShowingCachedSchedule)
        #expect(snapshot.currentSchedule == currentSchedule)
        #expect(snapshot.tomorrowSchedule == nil)
        #expect(snapshot.sourceDisplayName == "Cached Source")
        #expect(entry.renderState == .normal)
        #expect(entry.isShowingCachedSchedule)
    }

    @Test("Error state includes a concise message")
    func errorStateIncludesConciseMessage() throws {
        let savedAt = appSnapshotDate(hour: 10, minute: 0)
        let longErrorMessage = """
             Refresh failed.

             The prayer provider returned a response that could not be decoded because the upstream payload changed shape unexpectedly.
             """

        let snapshot = AppWidgetSnapshotBuilder.makeSnapshot(
            savedAt: savedAt,
            source: AppWidgetSnapshotSource(
                currentSchedule: nil,
                tomorrowSchedule: nil,
                isShowingCachedSchedule: false,
                errorMessage: longErrorMessage
            )
        )
        let entry = BarSalamWidgetTimelineBuilder.makeEntry(
            from: snapshot,
            at: savedAt,
            calendar: appSnapshotCalendar
        )
        let message = try #require(snapshot.errorMessage)

        #expect(message.hasPrefix("Refresh failed."))
        #expect(message.count <= AppWidgetSnapshotBuilder.maximumErrorMessageLength)
        #expect(!message.contains("\n"))
        #expect(message.hasSuffix("..."))
        #expect(entry.renderState == .error)
        #expect(entry.errorMessage == message)
    }
}

private func appSnapshotSchedule(
    dayOffset: Int,
    sourceDisplayName: String
) -> PrayerSchedule {
    let now = appSnapshotCalendar.date(
        byAdding: .day,
        value: dayOffset,
        to: appSnapshotDate(hour: 8, minute: 0)
    )!

    return PrayerScheduleFixtures.mockToday(
        calendar: appSnapshotCalendar,
        now: now,
        location: .mockJakarta,
        sourceDisplayName: sourceDisplayName
    )
}

private func appSnapshotDate(hour: Int, minute: Int) -> Date {
    appSnapshotCalendar.date(
        from: DateComponents(
            timeZone: appSnapshotCalendar.timeZone,
            year: 2026,
            month: 4,
            day: 24,
            hour: hour,
            minute: minute
        )
    )!
}

private var appSnapshotCalendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
    return calendar
}
