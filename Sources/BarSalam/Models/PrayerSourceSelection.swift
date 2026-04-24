import Foundation

enum PrayerSourceSelection: String, CaseIterable, Identifiable {
    case automatic = "Automatic"
    case alAdhan = "AlAdhan"
    case mock = "Mock"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .automatic:
            return "Automatic"
        case .alAdhan:
            return "AlAdhan"
        case .mock:
            return "Mock schedule"
        }
    }

    var providerID: String? {
        switch self {
        case .automatic:
            return nil
        case .alAdhan:
            return "aladhan"
        case .mock:
            return "mock"
        }
    }
}
