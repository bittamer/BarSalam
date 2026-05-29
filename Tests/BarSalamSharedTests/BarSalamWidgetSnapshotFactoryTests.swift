import BarSalamCore
import Foundation
import Testing
@testable import BarSalamShared

@Suite("BarSalam widget snapshot factory")
struct BarSalamWidgetSnapshotFactoryTests {
    @Test("Factory uses current schedule for widget metadata")
    func factoryUsesCurrentScheduleForWidgetMetadata() {
        let savedAt = Date(timeIntervalSinceReferenceDate: 1_000)
        let currentSchedule = schedule(
            date: savedAt,
            city: "Tokyo",
            countryCode: "JP",
            sourceDisplayName: "Japan: MWL"
        )

        let snapshot = BarSalamWidgetSnapshotFactory.makeSnapshot(
            savedAt: savedAt,
            currentSchedule: currentSchedule,
            tomorrowSchedule: nil,
            isShowingCachedSchedule: false,
            errorMessage: nil
        )

        #expect(snapshot.savedAt == savedAt)
        #expect(snapshot.currentSchedule == currentSchedule)
        #expect(snapshot.locationDisplayName == "Tokyo, JP")
        #expect(snapshot.sourceDisplayName == "Japan: MWL")
        #expect(snapshot.isShowingCachedSchedule == false)
        #expect(snapshot.errorMessage == nil)
    }

    @Test("Factory can publish cached error state")
    func factoryCanPublishCachedErrorState() {
        let savedAt = Date(timeIntervalSinceReferenceDate: 2_000)
        let currentSchedule = schedule(
            date: savedAt,
            city: "Jakarta",
            countryCode: "ID",
            sourceDisplayName: "Indonesia: MyQuran / Kemenag"
        )

        let snapshot = BarSalamWidgetSnapshotFactory.makeSnapshot(
            savedAt: savedAt,
            currentSchedule: currentSchedule,
            tomorrowSchedule: nil,
            isShowingCachedSchedule: true,
            errorMessage: " Refresh failed. "
        )

        #expect(snapshot.isShowingCachedSchedule)
        #expect(snapshot.errorMessage == "Refresh failed.")
    }

    @Test("Factory falls back to placeholders when no schedule is available")
    func factoryFallsBackToPlaceholdersWhenNoScheduleIsAvailable() {
        let snapshot = BarSalamWidgetSnapshotFactory.makeSnapshot(
            savedAt: Date(timeIntervalSinceReferenceDate: 3_000),
            currentSchedule: nil,
            tomorrowSchedule: nil,
            isShowingCachedSchedule: false,
            errorMessage: "   "
        )

        #expect(snapshot.locationDisplayName == BarSalamWidgetConstants.placeholderLocation)
        #expect(snapshot.sourceDisplayName == BarSalamWidgetConstants.placeholderSource)
        #expect(snapshot.errorMessage == nil)
        #expect(snapshot.hasScheduleData == false)
    }
}

private func schedule(
    date: Date,
    city: String,
    countryCode: String,
    sourceDisplayName: String
) -> PrayerSchedule {
    PrayerSchedule(
        date: date,
        location: LocationContext(
            city: city,
            countryCode: countryCode,
            timezoneIdentifier: "Asia/Tokyo",
            isManual: true
        ),
        sourceID: "test",
        sourceDisplayName: sourceDisplayName,
        fetchedAt: date,
        prayers: []
    )
}
