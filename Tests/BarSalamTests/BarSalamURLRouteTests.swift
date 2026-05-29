import Foundation
import Testing
@testable import BarSalam

@Suite("BarSalam URL routes")
struct BarSalamURLRouteTests {
    @Test("Parses supported host routes")
    func parsesSupportedHostRoutes() throws {
        #expect(BarSalamURLRoute(url: try #require(URL(string: "barsalam://open"))) == .open)
        #expect(BarSalamURLRoute(url: try #require(URL(string: "barsalam://settings"))) == .settings)
        #expect(BarSalamURLRoute(url: try #require(URL(string: "barsalam://refresh"))) == .refresh)
    }

    @Test("Parses path-style open route")
    func parsesPathStyleOpenRoute() throws {
        #expect(BarSalamURLRoute(url: try #require(URL(string: "barsalam:///open"))) == .open)
    }

    @Test("Rejects unsupported routes")
    func rejectsUnsupportedRoutes() throws {
        #expect(BarSalamURLRoute(url: try #require(URL(string: "https://open"))) == nil)
        #expect(BarSalamURLRoute(url: try #require(URL(string: "barsalam://unknown"))) == nil)
    }
}
