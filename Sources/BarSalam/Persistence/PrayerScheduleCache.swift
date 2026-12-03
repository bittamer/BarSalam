import BarSalamCore
import Foundation

struct PrayerScheduleCacheSnapshot: Codable, Equatable {
    var currentSchedule: PrayerSchedule
    var tomorrowSchedule: PrayerSchedule?
    var savedAt: Date
    var sourceSelection: String
    var locationMode: String

    func isStale(now: Date = Date(), calendar: Calendar? = nil) -> Bool {
        let calendar = calendar ?? currentSchedule.scheduleCalendar
        return !calendar.isDate(currentSchedule.date, inSameDayAs: now)
    }
}

final class PrayerScheduleCache {
    private let fileURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(fileManager: FileManager = .default) {
        let appSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            ?? fileManager.temporaryDirectory

        let directoryURL = appSupportURL.appendingPathComponent("BarSalam", isDirectory: true)
        fileURL = directoryURL.appendingPathComponent("PrayerScheduleCache.json")

        try? fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    func load() -> PrayerScheduleCacheSnapshot? {
        guard
            let data = try? Data(contentsOf: fileURL),
            let snapshot = try? decoder.decode(PrayerScheduleCacheSnapshot.self, from: data)
        else {
            return nil
        }

        return snapshot
    }

    func save(
        currentSchedule: PrayerSchedule,
        tomorrowSchedule: PrayerSchedule?,
        sourceSelection: PrayerSourceSelection,
        locationMode: LocationMode
    ) throws {
        let snapshot = PrayerScheduleCacheSnapshot(
            currentSchedule: currentSchedule,
            tomorrowSchedule: tomorrowSchedule,
            savedAt: Date(),
            sourceSelection: sourceSelection.rawValue,
            locationMode: locationMode.rawValue
        )

        let data = try encoder.encode(snapshot)
        try data.write(to: fileURL, options: [.atomic])
    }

    func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}
