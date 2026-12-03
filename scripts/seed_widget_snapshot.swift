#!/usr/bin/env swift

import Foundation

private enum Mode: String, CaseIterable {
    case normal
    case cached
    case stale
    case error
    case empty
    case missing
    case corrupt
    case longLocation = "long-location"
}

private struct Arguments {
    var mode: Mode
    var containerURL: URL
    var usesDefaultContainer: Bool
}

private struct WidgetSnapshot: Encodable {
    var schemaVersion = 1
    var savedAt: Date
    var currentSchedule: PrayerSchedule?
    var tomorrowSchedule: PrayerSchedule?
    var locationDisplayName: String
    var sourceDisplayName: String
    var isShowingCachedSchedule: Bool
    var errorMessage: String?
}

private struct PrayerSchedule: Encodable {
    var date: Date
    var location: LocationContext
    var sourceID: String
    var sourceDisplayName: String
    var fetchedAt: Date
    var prayers: [PrayerTime]
}

private struct LocationContext: Encodable {
    var latitude: Double?
    var longitude: Double?
    var city: String?
    var region: String?
    var countryCode: String?
    var timezoneIdentifier: String
    var isManual: Bool
}

private struct PrayerTime: Encodable {
    var name: String
    var date: Date
}

private let appGroupSuffix = "com.hubbi.BarSalam"
private let widgetExtensionBundleIdentifier = "com.hubbi.BarSalam.WidgetExtension"
private let widgetKind = "com.hubbi.BarSalam.nextPrayer"
private let snapshotRelativePath = "Library/Application Support/BarSalam/WidgetSnapshot.json"

// Top-level script code runs in order, so globals must be declared before the code that reads them.
// The fixture uses the Mac's time zone so "today" in the seeded schedule matches the local day.
private let fixtureLocation = LocationContext(
    latitude: -6.2088,
    longitude: 106.8456,
    city: "Jakarta",
    region: nil,
    countryCode: "ID",
    timezoneIdentifier: TimeZone.current.identifier,
    isManual: true
)

do {
    let arguments = try parseArguments()
    let snapshotURL = arguments.containerURL.appendingPathComponent(snapshotRelativePath)

    switch arguments.mode {
    case .missing:
        try? FileManager.default.removeItem(at: snapshotURL)
        print("Removed widget snapshot: \(snapshotURL.path)")
    case .corrupt:
        try FileManager.default.createDirectory(
            at: snapshotURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("not-json".utf8).write(to: snapshotURL, options: [.atomic])
        print("Wrote corrupt widget snapshot: \(snapshotURL.path)")
    default:
        let snapshot = makeSnapshot(for: arguments.mode)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)

        try FileManager.default.createDirectory(
            at: snapshotURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: snapshotURL, options: [.atomic])
        print("Seeded \(arguments.mode.rawValue) widget snapshot: \(snapshotURL.path)")
    }

    if arguments.usesDefaultContainer {
        clearCachedWidgetTimelines()
    }
} catch {
    fputs("seed_widget_snapshot.swift: \(error.localizedDescription)\n", stderr)
    fputs(usage(), stderr)
    exit(1)
}

private func parseArguments() throws -> Arguments {
    var mode: Mode?
    var containerPath = ProcessInfo.processInfo.environment["BAR_SALAM_WIDGET_CONTAINER"]
    var iterator = CommandLine.arguments.dropFirst().makeIterator()

    while let argument = iterator.next() {
        switch argument {
        case "-h", "--help":
            print(usage())
            exit(0)
        case "--container":
            guard let value = iterator.next() else {
                throw SeedError.missingValue("--container")
            }
            containerPath = value
        default:
            guard mode == nil, let parsedMode = Mode(rawValue: argument) else {
                throw SeedError.invalidArgument(argument)
            }
            mode = parsedMode
        }
    }

    guard let mode else {
        throw SeedError.missingMode
    }

    let containerURL = try containerPath.map { URL(fileURLWithPath: $0, isDirectory: true) }
        ?? defaultContainerURL()

    return Arguments(
        mode: mode,
        containerURL: containerURL,
        usesDefaultContainer: containerPath == nil
    )
}

/// WidgetKit stores each widget's timeline on disk and keeps using it until its reload date,
/// even after the widget is removed and added again. Removing the stored timelines makes the
/// next request reach the widget extension, which then reads the seeded snapshot.
private func clearCachedWidgetTimelines() {
    let timelinesURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Containers/\(widgetExtensionBundleIdentifier)", isDirectory: true)
        .appendingPathComponent("Data/SystemData/com.apple.chrono/timelines/\(widgetKind)", isDirectory: true)
    let timelineFiles = ((try? FileManager.default.contentsOfDirectory(
        at: timelinesURL,
        includingPropertiesForKeys: nil
    )) ?? []).filter { $0.pathExtension == "chrono-timeline" }

    var removedCount = 0
    for fileURL in timelineFiles where (try? FileManager.default.removeItem(at: fileURL)) != nil {
        removedCount += 1
    }

    print("Cleared \(removedCount) cached widget timeline(s). Remove the widget and add it again to load the seeded state.")
}

/// The app group is `<TeamID>.com.hubbi.BarSalam`, so the container folder depends on the
/// signing team. Use the one container that exists for this user.
private func defaultContainerURL() throws -> URL {
    let groupContainersURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Group Containers", isDirectory: true)
    let suffix = ".\(appGroupSuffix)"
    let candidates = ((try? FileManager.default.contentsOfDirectory(atPath: groupContainersURL.path)) ?? [])
        .filter { name in
            guard name.hasSuffix(suffix) else {
                return false
            }

            let teamIdentifier = name.dropLast(suffix.count)
            return teamIdentifier.count == 10 && teamIdentifier.allSatisfy { $0.isLetter || $0.isNumber }
        }
        .sorted()

    guard candidates.count == 1, let name = candidates.first else {
        throw SeedError.containerNotFound(candidates)
    }

    return groupContainersURL.appendingPathComponent(name, isDirectory: true)
}

private func usage() -> String {
    let modes = Mode.allCases.map(\.rawValue).joined(separator: "|")
    return """
    Usage: scripts/seed_widget_snapshot.swift <\(modes)> [--container PATH]

    Writes BarSalam widget QA fixtures to the app-group snapshot path under
    ~/Library/Group Containers/<TeamID>.com.hubbi.BarSalam. Launch a signed build once
    so that folder exists. Set BAR_SALAM_WIDGET_CONTAINER or pass --container to write
    somewhere else.

    """
}

private func makeSnapshot(for mode: Mode) -> WidgetSnapshot {
    let now = Date()
    let currentSchedule = schedule(
        dayOffset: mode == .stale ? -2 : 0,
        sourceDisplayName: sourceDisplayName(for: mode)
    )
    let tomorrowSchedule = mode == .stale || mode == .empty || mode == .error
        ? nil
        : schedule(dayOffset: 1, sourceDisplayName: sourceDisplayName(for: mode))

    switch mode {
    case .empty:
        return WidgetSnapshot(
            savedAt: now,
            currentSchedule: nil,
            tomorrowSchedule: nil,
            locationDisplayName: "Open BarSalam",
            sourceDisplayName: "Prayer times",
            isShowingCachedSchedule: false,
            errorMessage: nil
        )
    case .error:
        return WidgetSnapshot(
            savedAt: now,
            currentSchedule: nil,
            tomorrowSchedule: nil,
            locationDisplayName: "Open BarSalam",
            sourceDisplayName: "Prayer times",
            isShowingCachedSchedule: false,
            errorMessage: "Refresh failed. Check settings and try again."
        )
    case .stale:
        return WidgetSnapshot(
            savedAt: now,
            currentSchedule: currentSchedule,
            tomorrowSchedule: nil,
            locationDisplayName: "Tokyo, JP",
            sourceDisplayName: sourceDisplayName(for: mode),
            isShowingCachedSchedule: true,
            errorMessage: nil
        )
    case .longLocation:
        return WidgetSnapshot(
            savedAt: now,
            currentSchedule: currentSchedule,
            tomorrowSchedule: tomorrowSchedule,
            locationDisplayName: "Minato City, Tokyo Metropolis, Japan",
            sourceDisplayName: sourceDisplayName(for: mode),
            isShowingCachedSchedule: false,
            errorMessage: nil
        )
    case .cached:
        return WidgetSnapshot(
            savedAt: now,
            currentSchedule: currentSchedule,
            tomorrowSchedule: tomorrowSchedule,
            locationDisplayName: "Jakarta, ID",
            sourceDisplayName: sourceDisplayName(for: mode),
            isShowingCachedSchedule: true,
            errorMessage: nil
        )
    case .normal:
        return WidgetSnapshot(
            savedAt: now,
            currentSchedule: currentSchedule,
            tomorrowSchedule: tomorrowSchedule,
            locationDisplayName: "Jakarta, ID",
            sourceDisplayName: sourceDisplayName(for: mode),
            isShowingCachedSchedule: false,
            errorMessage: nil
        )
    case .missing, .corrupt:
        preconditionFailure("Handled before snapshot generation.")
    }
}

private func schedule(dayOffset: Int, sourceDisplayName: String) -> PrayerSchedule {
    let day = calendar.date(
        byAdding: .day,
        value: dayOffset,
        to: calendar.startOfDay(for: Date())
    ) ?? Date()

    return PrayerSchedule(
        date: day,
        location: fixtureLocation,
        sourceID: "qa-fixture",
        sourceDisplayName: sourceDisplayName,
        fetchedAt: Date(),
        prayers: [
            prayer("fajr", hour: 4, minute: 45, day: day),
            prayer("sunrise", hour: 5, minute: 58, day: day),
            prayer("dhuhr", hour: 12, minute: 2, day: day),
            prayer("asr", hour: 15, minute: 18, day: day),
            prayer("maghrib", hour: 17, minute: 58, day: day),
            prayer("isha", hour: 19, minute: 8, day: day)
        ]
    )
}

private func prayer(_ name: String, hour: Int, minute: Int, day: Date) -> PrayerTime {
    PrayerTime(
        name: name,
        date: calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    )
}

private func sourceDisplayName(for mode: Mode) -> String {
    switch mode {
    case .longLocation:
        return "Japan: MWL"
    case .cached, .stale:
        return "Cached QA fixture"
    default:
        return "Indonesia: MyQuran / Kemenag"
    }
}

private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .current
    return calendar
}

private enum SeedError: LocalizedError {
    case missingMode
    case missingValue(String)
    case invalidArgument(String)
    case containerNotFound([String])

    var errorDescription: String? {
        switch self {
        case .containerNotFound(let candidates):
            if candidates.isEmpty {
                return "No BarSalam app-group container found. Launch a signed build once, or pass --container."
            }

            return "Several BarSalam app-group containers found (\(candidates.joined(separator: ", "))). Pass --container."
        case .missingMode:
            return "Missing fixture mode."
        case .missingValue(let option):
            return "Missing value for \(option)."
        case .invalidArgument(let argument):
            return "Invalid argument: \(argument)."
        }
    }
}
