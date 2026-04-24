import Foundation

public enum PrayerProviderError: Error, LocalizedError {
    case unsupportedLocation(String)
    case invalidURL
    case invalidResponse
    case apiError(code: Int, status: String)
    case missingTiming(PrayerName)
    case invalidTiming(prayer: PrayerName, value: String)
    case parsing(String)

    public var errorDescription: String? {
        switch self {
        case .unsupportedLocation(let reason):
            return reason
        case .invalidURL:
            return "The prayer-time request could not be built."
        case .invalidResponse:
            return "The prayer-time source returned an invalid response."
        case .apiError(_, let status):
            return "The prayer-time source returned an error: \(status)."
        case .missingTiming(let prayer):
            return "The prayer-time source did not include \(prayer.displayName)."
        case .invalidTiming(let prayer, let value):
            return "The prayer-time source returned an invalid \(prayer.displayName) time: \(value)."
        case .parsing(let reason):
            return reason
        }
    }
}
