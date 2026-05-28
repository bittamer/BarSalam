import BarSalamShared
import SwiftUI
import WidgetKit

struct BarSalamWidgetEntry: TimelineEntry {
    let date: Date
}

struct BarSalamWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> BarSalamWidgetEntry {
        BarSalamWidgetEntry(date: Date())
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (BarSalamWidgetEntry) -> Void
    ) {
        completion(BarSalamWidgetEntry(date: Date()))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<BarSalamWidgetEntry>) -> Void
    ) {
        let now = Date()
        let nextRefresh = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now
        let timeline = Timeline(
            entries: [BarSalamWidgetEntry(date: now)],
            policy: .after(nextRefresh)
        )

        completion(timeline)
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

            Text("Open BarSalam to load widget data")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Text(entry.date, style: .time)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.tertiary)
        }
        .containerBackground(.background, for: .widget)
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
