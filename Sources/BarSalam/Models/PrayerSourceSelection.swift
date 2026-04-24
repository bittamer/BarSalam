import Foundation

enum PrayerSourceSelection: String, CaseIterable, Identifiable {
    case automatic = "Automatic"
    case indonesiaMyQuran = "Indonesia MyQuran"
    case japanMuslimWorldLeague = "Japan Muslim World League"
    case alAdhan = "AlAdhan"
    case mock = "Mock"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .automatic:
            return "Automatic"
        case .indonesiaMyQuran:
            return "Indonesia: MyQuran / Kemenag"
        case .japanMuslimWorldLeague:
            return "Japan: MWL"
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
        case .indonesiaMyQuran:
            return "myquran_indonesia"
        case .japanMuslimWorldLeague:
            return "japan_mwl"
        case .alAdhan:
            return "aladhan"
        case .mock:
            return "mock"
        }
    }
}
