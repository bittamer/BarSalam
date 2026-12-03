import BarSalamCore
import Foundation
import Security

public enum BarSalamWidgetConstants {
    public static let kind = "com.hubbi.BarSalam.nextPrayer"

    /// Suffix of the shared app group. The full identifier is prefixed with the signing
    /// team ID (`<TeamID>.com.hubbi.BarSalam`), which is how macOS authorizes group containers.
    public static let appGroupSuffix = "com.hubbi.BarSalam"

    /// The app group this process is signed for, read from its code-signing entitlements.
    /// `nil` when the process has no app group entitlement, such as a `swift run` build.
    public static var appGroupIdentifier: String? {
        appGroupIdentifier(in: signedAppGroupIdentifiers())
    }

    static func appGroupIdentifier(in signedIdentifiers: [String]) -> String? {
        signedIdentifiers.first { $0.hasSuffix(".\(appGroupSuffix)") }
    }

    private static func signedAppGroupIdentifiers() -> [String] {
        guard
            let task = SecTaskCreateFromSelf(nil),
            let value = SecTaskCopyValueForEntitlement(
                task,
                "com.apple.security.application-groups" as CFString,
                nil
            )
        else {
            return []
        }

        return value as? [String] ?? []
    }

    public static let expectedDailyEntryCount = PrayerName.allCases.count

    public static let placeholderLocation = "Open BarSalam"
    public static let placeholderSource = "Prayer times"
}
