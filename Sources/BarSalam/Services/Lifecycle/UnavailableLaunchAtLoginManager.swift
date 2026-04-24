import Foundation

@MainActor
final class UnavailableLaunchAtLoginManager: LaunchAtLoginManaging {
    var isEnabled: Bool { false }
    var statusDescription: String { "Unavailable outside app bundle" }

    func setEnabled(_ enabled: Bool) throws {
        if enabled {
            throw LaunchAtLoginError.unavailableOutsideAppBundle
        }
    }
}

enum LaunchAtLoginError: Error, LocalizedError {
    case unavailableOutsideAppBundle

    var errorDescription: String? {
        "Launch at login is only available from the packaged app."
    }
}
