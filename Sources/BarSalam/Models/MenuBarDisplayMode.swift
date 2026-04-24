import Foundation

enum MenuBarDisplayMode: String, CaseIterable, Identifiable {
    case iconOnly = "Icon Only"
    case nextPrayer = "Next Prayer"
    case countdown = "Countdown"

    var id: String { rawValue }
}
