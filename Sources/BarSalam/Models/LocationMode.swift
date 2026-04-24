import Foundation

enum LocationMode: String, CaseIterable, Identifiable {
    case automatic = "Automatic"
    case manual = "Manual"

    var id: String { rawValue }
}
