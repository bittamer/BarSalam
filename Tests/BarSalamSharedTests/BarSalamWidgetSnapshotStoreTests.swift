import Foundation
import Testing
@testable import BarSalamShared

@Suite("BarSalam widget snapshot store")
struct BarSalamWidgetSnapshotStoreTests {
    @Test("Snapshot URL uses expected shared container path")
    func snapshotURLUsesExpectedSharedContainerPath() {
        let containerURL = URL(fileURLWithPath: "/tmp/BarSalamContainer", isDirectory: true)
        let snapshotURL = BarSalamWidgetSnapshotStore.snapshotURL(in: containerURL)

        #expect(snapshotURL.path == "/tmp/BarSalamContainer/Library/Application Support/BarSalam/WidgetSnapshot.json")
    }

    @Test("Save creates directory and load returns snapshot")
    func saveCreatesDirectoryAndLoadReturnsSnapshot() throws {
        let temporaryDirectory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: temporaryDirectory) }

        let store = BarSalamWidgetSnapshotStore(containerURL: temporaryDirectory)
        let savedAt = Date(timeIntervalSinceReferenceDate: 800)
        let snapshot = BarSalamWidgetSnapshot(
            savedAt: savedAt,
            locationDisplayName: "Tokyo, JP",
            sourceDisplayName: "Test Source",
            isShowingCachedSchedule: true
        )

        try store.save(snapshot)

        #expect(FileManager.default.fileExists(atPath: store.fileURL.path))
        #expect(store.load() == snapshot)
        #expect(store.loadOutcome() == .found(snapshot))
    }

    @Test("Save writes readable sorted JSON")
    func saveWritesReadableSortedJSON() throws {
        let temporaryDirectory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: temporaryDirectory) }

        let store = BarSalamWidgetSnapshotStore(containerURL: temporaryDirectory)
        let snapshot = BarSalamWidgetSnapshot(
            savedAt: Date(timeIntervalSinceReferenceDate: 900),
            locationDisplayName: "Tokyo, JP",
            sourceDisplayName: "Test Source",
            isShowingCachedSchedule: true,
            errorMessage: "Refresh failed"
        )

        try store.save(snapshot)

        let json = try String(contentsOf: store.fileURL, encoding: .utf8)
        let errorMessageRange = try #require(json.range(of: "\"errorMessage\""))
        let cachedRange = try #require(json.range(of: "\"isShowingCachedSchedule\""))
        let locationRange = try #require(json.range(of: "\"locationDisplayName\""))
        let savedAtRange = try #require(json.range(of: "\"savedAt\""))
        let schemaRange = try #require(json.range(of: "\"schemaVersion\""))
        let sourceRange = try #require(json.range(of: "\"sourceDisplayName\""))

        #expect(json.contains("\n  \""))
        #expect(errorMessageRange.lowerBound < cachedRange.lowerBound)
        #expect(cachedRange.lowerBound < locationRange.lowerBound)
        #expect(locationRange.lowerBound < savedAtRange.lowerBound)
        #expect(savedAtRange.lowerBound < schemaRange.lowerBound)
        #expect(schemaRange.lowerBound < sourceRange.lowerBound)
    }

    @Test("Save atomically overwrites an existing snapshot")
    func saveAtomicallyOverwritesExistingSnapshot() throws {
        let temporaryDirectory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: temporaryDirectory) }

        let store = BarSalamWidgetSnapshotStore(containerURL: temporaryDirectory)
        let firstSnapshot = BarSalamWidgetSnapshot(
            savedAt: Date(timeIntervalSinceReferenceDate: 1_000),
            locationDisplayName: "Tokyo, JP",
            sourceDisplayName: "First Source"
        )
        let secondSnapshot = BarSalamWidgetSnapshot(
            savedAt: Date(timeIntervalSinceReferenceDate: 2_000),
            locationDisplayName: "Jakarta, ID",
            sourceDisplayName: "Second Source",
            isShowingCachedSchedule: true
        )

        try store.save(firstSnapshot)
        try store.save(secondSnapshot)

        let rawData = try String(contentsOf: store.fileURL, encoding: .utf8)
        #expect(store.load() == secondSnapshot)
        #expect(rawData.contains("Second Source"))
        #expect(!rawData.contains("First Source"))
    }

    @Test("Missing file returns empty missing outcome")
    func missingFileReturnsEmptyMissingOutcome() throws {
        let temporaryDirectory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: temporaryDirectory) }

        let store = BarSalamWidgetSnapshotStore(containerURL: temporaryDirectory)
        let outcome = store.loadOutcome()

        switch outcome {
        case .missing(let snapshot):
            #expect(snapshot.hasScheduleData == false)
            #expect(snapshot.errorMessage == nil)
        case .found, .corrupt:
            Issue.record("Expected missing outcome.")
        }
    }

    @Test("Corrupt file returns corrupt outcome")
    func corruptFileReturnsCorruptOutcome() throws {
        let temporaryDirectory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: temporaryDirectory) }

        let store = BarSalamWidgetSnapshotStore(containerURL: temporaryDirectory)
        try FileManager.default.createDirectory(
            at: store.fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("not-json".utf8).write(to: store.fileURL)

        let outcome = store.loadOutcome()

        switch outcome {
        case .corrupt(let snapshot):
            #expect(snapshot.hasScheduleData == false)
            #expect(snapshot.errorMessage == "Widget data could not be read.")
        case .found, .missing:
            Issue.record("Expected corrupt outcome.")
        }
    }
}

private func makeTemporaryDirectory() throws -> URL {
    let directoryURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("BarSalamSharedTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
    return directoryURL
}
