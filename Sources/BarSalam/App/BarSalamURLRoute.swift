import Foundation

enum BarSalamURLRoute: Equatable {
    case open
    case settings
    case refresh

    init?(url: URL) {
        guard url.scheme?.lowercased() == "barsalam" else {
            return nil
        }

        let routeName = Self.routeName(from: url)

        switch routeName {
        case "open", "":
            self = .open
        case "settings":
            self = .settings
        case "refresh":
            self = .refresh
        default:
            return nil
        }
    }

    private static func routeName(from url: URL) -> String {
        if let host = url.host, !host.isEmpty {
            return host.lowercased()
        }

        return url.pathComponents
            .first { component in
                component != "/"
            }?
            .lowercased()
            ?? ""
    }
}
