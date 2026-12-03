import Foundation

public struct PrayerProgress: Equatable, Sendable {
    public var previousPrayer: PrayerTime?
    public var nextPrayer: PrayerTime?
    public var countdown: TimeInterval?
    public var didUseTomorrowSchedule: Bool

    public init(
        previousPrayer: PrayerTime?,
        nextPrayer: PrayerTime?,
        countdown: TimeInterval?,
        didUseTomorrowSchedule: Bool
    ) {
        self.previousPrayer = previousPrayer
        self.nextPrayer = nextPrayer
        self.countdown = countdown
        self.didUseTomorrowSchedule = didUseTomorrowSchedule
    }

    public var hasUpcomingPrayer: Bool {
        nextPrayer != nil
    }
}

public enum NextPrayerCalculator {
    public static func progress(
        now: Date,
        today: PrayerSchedule?,
        tomorrow: PrayerSchedule? = nil
    ) -> PrayerProgress {
        let todayPrayers = today?.orderedPrayers ?? []
        let previousPrayer = todayPrayers.last { $0.date <= now }

        if let nextPrayer = todayPrayers.first(where: { $0.date > now }) {
            return PrayerProgress(
                previousPrayer: previousPrayer,
                nextPrayer: nextPrayer,
                countdown: nextPrayer.date.timeIntervalSince(now),
                didUseTomorrowSchedule: false
            )
        }

        if let tomorrowPrayer = tomorrow?.orderedPrayers.first(where: { $0.date > now }) {
            return PrayerProgress(
                previousPrayer: previousPrayer,
                nextPrayer: tomorrowPrayer,
                countdown: tomorrowPrayer.date.timeIntervalSince(now),
                didUseTomorrowSchedule: true
            )
        }

        return PrayerProgress(
            previousPrayer: previousPrayer,
            nextPrayer: nil,
            countdown: nil,
            didUseTomorrowSchedule: false
        )
    }
}
