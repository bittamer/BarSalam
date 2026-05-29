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

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.accentColor)

                Text("BarSalam")
                    .font(.headline)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Text("Prayer times")
                .font(.title3.weight(.semibold))
                .lineLimit(1)

            Text(detailText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Text(entry.date, style: .time)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.tertiary)
        }
        .containerBackground(.background, for: .widget)
    }

    private var detailText: String {
        if let errorMessage = entry.errorMessage {
            return errorMessage
        }

        switch entry.renderState {
        case .placeholder, .empty:
            return "Open BarSalam to load widget data"
        case .normal:
            if let nextPrayer = entry.nextPrayer {
                return "Next: \(nextPrayer.name.displayName)"
            }

            return "No upcoming prayer found"
        case .stale:
            return "Refresh needed"
        case .error:
            return "Widget data unavailable"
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
