import Foundation

@MainActor
protocol LaunchAtLoginManaging {
    var isEnabled: Bool { get }
    var statusDescription: String { get }

    func setEnabled(_ enabled: Bool) throws
}
