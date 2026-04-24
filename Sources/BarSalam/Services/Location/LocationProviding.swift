import BarSalamCore
import Foundation

@MainActor
protocol LocationProviding: AnyObject {
    var authorizationStatusDescription: String { get }

    func currentLocation() async throws -> LocationContext
}
