import Foundation

public enum BarSalamWidgetSnapshotStoreError: Error, Equatable, LocalizedError, Sendable {
    case appGroupEntitlementMissing
    case appGroupContainerUnavailable(String)

    public var errorDescription: String? {
        switch self {
        case .appGroupEntitlementMissing:
            return "This build is not signed with the BarSalam app group entitlement."
        case .appGroupContainerUnavailable(let identifier):
            return "Unable to access app group container \(identifier)."
        }
    }
}

public enum BarSalamWidgetSnapshotLoadOutcome: Equatable, Sendable {
    case found(BarSalamWidgetSnapshot)
    case missing(BarSalamWidgetSnapshot)
    case corrupt(BarSalamWidgetSnapshot)

    public var snapshot: BarSalamWidgetSnapshot {
        switch self {
        case .found(let snapshot), .missing(let snapshot), .corrupt(let snapshot):
            return snapshot
        }
    }
}

public struct BarSalamWidgetSnapshotStore {
    public static let directoryPath = "Library/Application Support/BarSalam"
    public static let fileName = "WidgetSnapshot.json"

    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public init(containerURL: URL) {
        self.init(fileURL: Self.snapshotURL(in: containerURL))
    }

    public init(
        appGroupIdentifier: String? = BarSalamWidgetConstants.appGroupIdentifier,
        fileManager: FileManager = .default
    ) throws {
        guard let appGroupIdentifier else {
            throw BarSalamWidgetSnapshotStoreError.appGroupEntitlementMissing
        }

        guard let containerURL = fileManager.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) else {
            throw BarSalamWidgetSnapshotStoreError.appGroupContainerUnavailable(appGroupIdentifier)
        }

        self.init(containerURL: containerURL)
    }

    public static func snapshotURL(in containerURL: URL) -> URL {
        containerURL
            .appendingPathComponent(directoryPath, isDirectory: true)
            .appendingPathComponent(fileName, isDirectory: false)
    }

    public func load() -> BarSalamWidgetSnapshot {
        loadOutcome().snapshot
    }

    public func loadOutcome() -> BarSalamWidgetSnapshotLoadOutcome {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return .missing(.empty())
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let snapshot = try Self.decoder.decode(BarSalamWidgetSnapshot.self, from: data)
            return .found(snapshot)
        } catch {
            return .corrupt(
                .empty(errorMessage: "Widget data could not be read.")
            )
        }
    }

    public func save(_ snapshot: BarSalamWidgetSnapshot) throws {
        let directoryURL = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )

        let data = try Self.encoder.encode(snapshot)
        try data.write(to: fileURL, options: [.atomic])
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    private static var decoder: JSONDecoder {
        JSONDecoder()
    }
}
