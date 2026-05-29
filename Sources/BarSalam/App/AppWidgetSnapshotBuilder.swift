import BarSalamCore
import BarSalamShared
import Foundation

struct AppWidgetSnapshotSource {
    var currentSchedule: PrayerSchedule?
    var tomorrowSchedule: PrayerSchedule?
    var isShowingCachedSchedule: Bool
    var errorMessage: String?
}

enum AppWidgetSnapshotBuilder {
    static let maximumErrorMessageLength = 120

    static func makeSnapshot(
        savedAt: Date = Date(),
        source: AppWidgetSnapshotSource
    ) -> BarSalamWidgetSnapshot {
        BarSalamWidgetSnapshotFactory.makeSnapshot(
            savedAt: savedAt,
            currentSchedule: source.currentSchedule,
            tomorrowSchedule: source.tomorrowSchedule,
            isShowingCachedSchedule: source.isShowingCachedSchedule,
            errorMessage: conciseErrorMessage(source.errorMessage)
        )
    }

    private static func conciseErrorMessage(_ errorMessage: String?) -> String? {
        guard let errorMessage else {
            return nil
        }

        let collapsedMessage = errorMessage
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        guard !collapsedMessage.isEmpty else {
            return nil
        }

        guard collapsedMessage.count > maximumErrorMessageLength else {
            return collapsedMessage
        }

        let endIndex = collapsedMessage.index(
            collapsedMessage.startIndex,
            offsetBy: maximumErrorMessageLength - 3
        )
        let shortenedMessage = collapsedMessage[..<endIndex]
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return "\(shortenedMessage)..."
    }
}
