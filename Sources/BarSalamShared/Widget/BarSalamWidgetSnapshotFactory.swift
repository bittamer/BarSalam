import BarSalamCore
import Foundation

public enum BarSalamWidgetSnapshotFactory {
    public static func makeSnapshot(
        savedAt: Date = Date(),
        currentSchedule: PrayerSchedule?,
        tomorrowSchedule: PrayerSchedule?,
        isShowingCachedSchedule: Bool,
        errorMessage: String?
    ) -> BarSalamWidgetSnapshot {
        let displaySchedule = currentSchedule ?? tomorrowSchedule

        return BarSalamWidgetSnapshot(
            savedAt: savedAt,
            currentSchedule: currentSchedule,
            tomorrowSchedule: tomorrowSchedule,
            locationDisplayName: displaySchedule?.location.displayName
                ?? BarSalamWidgetConstants.placeholderLocation,
            sourceDisplayName: displaySchedule?.sourceDisplayName
                ?? BarSalamWidgetConstants.placeholderSource,
            isShowingCachedSchedule: isShowingCachedSchedule,
            errorMessage: normalizedErrorMessage(errorMessage)
        )
    }

    private static func normalizedErrorMessage(_ errorMessage: String?) -> String? {
        guard let errorMessage else {
            return nil
        }

        let trimmedMessage = errorMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedMessage.isEmpty ? nil : trimmedMessage
    }
}
