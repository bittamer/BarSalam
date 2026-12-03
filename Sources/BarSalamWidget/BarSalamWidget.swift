import BarSalamCore
import BarSalamShared
import SwiftUI
import WidgetKit

extension BarSalamWidgetEntry: @retroactive TimelineEntry {}

struct BarSalamWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> BarSalamWidgetEntry {
        BarSalamWidgetEntry.placeholder()
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (BarSalamWidgetEntry) -> Void
    ) {
        let now = Date()
        let snapshot = context.isPreview ? .empty(savedAt: now) : loadSnapshot()
        completion(
            BarSalamWidgetTimelineBuilder.makeEntry(
                from: snapshot,
                at: now
            )
        )
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<BarSalamWidgetEntry>) -> Void
    ) {
        let now = Date()
        let snapshot = loadSnapshot()
        let barSalamTimeline = BarSalamWidgetTimelineBuilder.buildTimeline(
            from: snapshot,
            now: now
        )

        let timeline = Timeline(
            entries: barSalamTimeline.entries,
            policy: .after(barSalamTimeline.reloadAfter)
        )

        completion(timeline)
    }

    private func loadSnapshot() -> BarSalamWidgetSnapshot {
        do {
            return try BarSalamWidgetSnapshotStore().load()
        } catch {
            return .empty(errorMessage: "Open BarSalam to load widget data.")
        }
    }
}

struct BarSalamWidgetView: View {
    let entry: BarSalamWidgetEntry
    @Environment(\.widgetFamily) private var widgetFamily

    var body: some View {
        Group {
            switch widgetFamily {
            case .systemMedium:
                MediumPrayerWidgetView(entry: entry)
            default:
                SmallPrayerWidgetView(entry: entry)
            }
        }
        .containerBackground(.background, for: .widget)
        .widgetURL(URL(string: "barsalam://open"))
    }
}

private struct SmallPrayerWidgetView: View {
    let entry: BarSalamWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            WidgetHeader()

            if entry.shouldShowStateOnly {
                // The state view already says what is wrong, so the status label is left out.
                WidgetStateView(entry: entry, compact: true)

                Spacer(minLength: 0)
            } else {
                Spacer(minLength: 2)

                NextPrayerBlock(entry: entry, compact: true)

                Spacer(minLength: 2)

                WidgetStatusLabel(entry: entry)
            }

            if let locationText = entry.locationText {
                WidgetMetadataLine(systemImage: "location", text: locationText)
            }
        }
    }
}

private struct MediumPrayerWidgetView: View {
    let entry: BarSalamWidgetEntry

    var body: some View {
        if entry.shouldShowStateOnly {
            stateLayout
        } else {
            scheduleLayout
        }
    }

    /// One full-width column: there is no schedule to list, so the state is shown once.
    private var stateLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            WidgetHeader()

            WidgetStateView(entry: entry, compact: false)

            Spacer(minLength: 0)

            HStack(spacing: 14) {
                if let locationText = entry.locationText {
                    WidgetMetadataLine(systemImage: "location", text: locationText)
                }

                if let sourceText = entry.sourceText {
                    WidgetMetadataLine(systemImage: "checkmark.seal", text: sourceText)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var scheduleLayout: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                WidgetHeader()

                NextPrayerBlock(entry: entry, compact: false)

                Spacer(minLength: 0)

                WidgetStatusLabel(entry: entry)

                if let locationText = entry.locationText {
                    WidgetMetadataLine(systemImage: "location", text: locationText)
                }

                if let sourceText = entry.sourceText {
                    WidgetMetadataLine(systemImage: "checkmark.seal", text: sourceText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if entry.orderedPrayers.isEmpty {
                // Only tomorrow's schedule is available, so there is no list for today.
                Spacer(minLength: 0)
                    .frame(maxWidth: .infinity)
            } else {
                PrayerListView(entry: entry)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct WidgetHeader: View {
    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 18, height: 18)

            Text("BarSalam")
                .font(.headline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 0)
        }
    }
}

private struct NextPrayerBlock: View {
    let entry: BarSalamWidgetEntry
    var compact: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 6) {
            Text(entry.nextPrayer?.name.displayName ?? "No upcoming prayer")
                .font(compact ? .title2.weight(.semibold) : .title.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            HStack(alignment: .firstTextBaseline, spacing: 7) {
                if let date = entry.nextPrayer?.date {
                    Text(entry.timeText(for: date))
                        .font(compact ? .title3.weight(.medium).monospacedDigit() : .title2.weight(.medium).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                } else {
                    Text("--:--")
                        .font(compact ? .title3.weight(.medium).monospacedDigit() : .title2.weight(.medium).monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                if let countdownReferenceDate = entry.countdownReferenceDate {
                    Text(countdownReferenceDate, style: .relative)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }

            if entry.didUseTomorrowSchedule {
                Text("Tomorrow")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

private struct PrayerListView: View {
    let entry: BarSalamWidgetEntry

    var body: some View {
        VStack(spacing: 3) {
            ForEach(entry.orderedPrayers) { prayer in
                PrayerRow(
                    prayer: prayer,
                    isNext: prayer.name == entry.nextPrayer?.name && !entry.didUseTomorrowSchedule,
                    timeZoneIdentifier: entry.timeZoneIdentifier
                )
            }
        }
        .padding(.top, 1)
    }
}

private struct PrayerRow: View {
    let prayer: PrayerTime
    var isNext: Bool
    var timeZoneIdentifier: String

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(isNext ? Color.accentColor : Color.secondary.opacity(0.28))
                .frame(width: 6, height: 6)

            Text(prayer.name.displayName)
                .font(.caption.weight(isNext ? .semibold : .regular))
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            Spacer(minLength: 6)

            Text(PrayerTimeFormatter.timeText(for: prayer.date, timeZoneIdentifier: timeZoneIdentifier))
                .font(.caption.monospacedDigit().weight(isNext ? .semibold : .regular))
                .foregroundStyle(isNext ? Color.primary : Color.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background {
            if isNext {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.accentColor.opacity(0.12))
            }
        }
    }
}

private struct WidgetStatusLabel: View {
    let entry: BarSalamWidgetEntry

    var body: some View {
        if let statusText = entry.statusText {
            Label(statusText, systemImage: entry.statusSystemImage)
                .font(.caption2.weight(.medium))
                .foregroundStyle(entry.statusTint)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}

private struct WidgetMetadataLine: View {
    var systemImage: String
    var text: String

    var body: some View {
        Label {
            Text(text)
                .font(.caption2)
                .lineLimit(1)
                .truncationMode(.middle)
                .foregroundStyle(.secondary)
        } icon: {
            Image(systemName: systemImage)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.tertiary)
                .frame(width: 12)
        }
    }
}

private struct WidgetStateView: View {
    let entry: BarSalamWidgetEntry
    var compact: Bool

    var body: some View {
        if compact {
            VStack(alignment: .leading, spacing: 5) {
                icon
                text
            }
        } else {
            HStack(alignment: .top, spacing: 10) {
                icon
                text
            }
        }
    }

    private var icon: some View {
        Image(systemName: entry.stateSystemImage)
            .font(.system(size: compact ? 20 : 24, weight: .semibold))
            .foregroundStyle(entry.statusTint)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 5) {
            Text(entry.stateTitle)
                .font(compact ? .headline.weight(.semibold) : .title3.weight(.semibold))
                .lineLimit(2)
                .minimumScaleFactor(0.75)

            Text(entry.stateMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)
                .minimumScaleFactor(0.78)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct BarSalamNextPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: BarSalamWidgetConstants.kind,
            provider: BarSalamWidgetProvider()
        ) { entry in
            BarSalamWidgetView(entry: entry)
        }
        .configurationDisplayName("BarSalam")
        .description("Shows your next prayer time.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct BarSalamWidgetBundle: WidgetBundle {
    var body: some Widget {
        BarSalamNextPrayerWidget()
    }
}

private extension BarSalamWidgetEntry {
    func timeText(for date: Date) -> String {
        PrayerTimeFormatter.timeText(for: date, timeZoneIdentifier: timeZoneIdentifier)
    }

    /// `nil` while the snapshot only carries the placeholder text, which is not a location.
    var locationText: String? {
        locationDisplayName.isEmpty || locationDisplayName == BarSalamWidgetConstants.placeholderLocation
            ? nil
            : locationDisplayName
    }

    /// `nil` while the snapshot only carries the placeholder text, which is not a source.
    var sourceText: String? {
        sourceDisplayName.isEmpty || sourceDisplayName == BarSalamWidgetConstants.placeholderSource
            ? nil
            : sourceDisplayName
    }

    var shouldShowStateOnly: Bool {
        switch renderState {
        case .placeholder, .empty, .error:
            return true
        case .normal, .stale:
            return nextPrayer == nil
        }
    }

    var statusText: String? {
        if let errorMessage, !errorMessage.isEmpty, renderState != .error {
            return errorMessage
        }

        if isShowingCachedSchedule {
            return "Showing cached times"
        }

        if renderState == .stale || isExpired {
            return "Refresh needed"
        }

        if isStale {
            return "Cached"
        }

        return nil
    }

    var statusSystemImage: String {
        if renderState == .stale || isExpired {
            return "clock.arrow.circlepath"
        }

        if errorMessage != nil {
            return "exclamationmark.triangle"
        }

        return "externaldrive"
    }

    var statusTint: Color {
        switch renderState {
        case .error:
            return .red
        case .stale:
            return .orange
        case .placeholder, .empty:
            return .secondary
        case .normal:
            return errorMessage == nil ? .secondary : .orange
        }
    }

    var stateSystemImage: String {
        switch renderState {
        case .placeholder, .empty:
            return "moon.stars"
        case .normal:
            return "clock"
        case .stale:
            return "clock.arrow.circlepath"
        case .error:
            return "exclamationmark.triangle"
        }
    }

    var stateTitle: String {
        switch renderState {
        case .placeholder, .empty:
            return "Open BarSalam"
        case .normal:
            return "No upcoming prayer found"
        case .stale:
            return "Refresh needed"
        case .error:
            return "Widget data unavailable"
        }
    }

    var stateMessage: String {
        if let errorMessage, !errorMessage.isEmpty {
            return errorMessage
        }

        switch renderState {
        case .placeholder, .empty:
            return "Open BarSalam to load prayer times."
        case .normal:
            return "Open BarSalam to refresh today's schedule."
        case .stale:
            return "Saved prayer times are out of date. Open BarSalam to refresh."
        case .error:
            return "Open BarSalam to load widget data."
        }
    }
}

#if DEBUG
struct BarSalamWidgetViewPreviews: PreviewProvider {
    static var previews: some View {
        Group {
            BarSalamWidgetView(entry: .previewNormal)
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("Small Normal")

            BarSalamWidgetView(entry: .previewStale)
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("Small Stale")

            BarSalamWidgetView(entry: .previewEmpty)
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("Small Empty")

            BarSalamWidgetView(entry: .previewLongLocation)
                .previewContext(WidgetPreviewContext(family: .systemMedium))
                .previewDisplayName("Medium Long Location")

            BarSalamWidgetView(entry: .previewError)
                .previewContext(WidgetPreviewContext(family: .systemMedium))
                .previewDisplayName("Medium Error")
        }
    }
}

private extension BarSalamWidgetEntry {
    static var previewNormal: BarSalamWidgetEntry {
        let prayers = previewPrayers()
        return BarSalamWidgetEntry(
            date: previewDate(hour: 13, minute: 0),
            renderState: .normal,
            nextPrayer: prayers[3],
            countdownReferenceDate: prayers[3].date,
            orderedPrayers: prayers,
            locationDisplayName: "Jakarta, ID",
            sourceDisplayName: "Indonesia: MyQuran / Kemenag"
        )
    }

    static var previewLongLocation: BarSalamWidgetEntry {
        var entry = previewNormal
        entry.locationDisplayName = "Minato City, Tokyo Metropolis, JP"
        entry.sourceDisplayName = "Japan: MWL"
        return entry
    }

    static var previewStale: BarSalamWidgetEntry {
        BarSalamWidgetEntry(
            date: previewDate(hour: 8, minute: 0),
            renderState: .stale,
            locationDisplayName: "Tokyo, JP",
            sourceDisplayName: "Japan: MWL",
            isShowingCachedSchedule: true,
            isStale: true,
            isExpired: true
        )
    }

    static var previewEmpty: BarSalamWidgetEntry {
        BarSalamWidgetEntry(
            date: previewDate(hour: 8, minute: 0),
            renderState: .empty
        )
    }

    static var previewError: BarSalamWidgetEntry {
        BarSalamWidgetEntry(
            date: previewDate(hour: 8, minute: 0),
            renderState: .error,
            errorMessage: "Open BarSalam to load widget data."
        )
    }

    static func previewPrayers() -> [PrayerTime] {
        [
            PrayerTime(name: .fajr, date: previewDate(hour: 4, minute: 45)),
            PrayerTime(name: .sunrise, date: previewDate(hour: 5, minute: 58)),
            PrayerTime(name: .dhuhr, date: previewDate(hour: 12, minute: 2)),
            PrayerTime(name: .asr, date: previewDate(hour: 15, minute: 18)),
            PrayerTime(name: .maghrib, date: previewDate(hour: 17, minute: 58)),
            PrayerTime(name: .isha, date: previewDate(hour: 19, minute: 8))
        ]
    }

    static func previewDate(hour: Int, minute: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Jakarta")!
        return calendar.date(
            from: DateComponents(
                timeZone: calendar.timeZone,
                year: 2026,
                month: 5,
                day: 29,
                hour: hour,
                minute: minute
            )
        )!
    }
}
#endif
