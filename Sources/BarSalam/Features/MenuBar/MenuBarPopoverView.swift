import AppKit
import SwiftUI

struct MenuBarPopoverView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            VStack(spacing: 0) {
                ForEach(appState.todaysPrayerTimes) { prayer in
                    PrayerTimeRow(prayer: prayer)

                    if prayer.id != appState.todaysPrayerTimes.last?.id {
                        Divider()
                    }
                }
            }
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            footer
        }
        .padding(16)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(Color.accentColor)

                Text("BarSalam")
                    .font(.headline)

                Spacer()

                Button {
                    appState.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help("Refresh prayer times")
            }

            Text(appState.locationSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("Source: \(appState.sourceSummary)")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let errorMessage = appState.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    private var footer: some View {
        HStack {
            if let lastUpdated = appState.lastUpdated {
                Text("Updated \(lastUpdated, style: .time)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Not updated yet")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Settings") {
                NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            }

            Button("Quit") {
                NSApp.terminate(nil)
            }
        }
    }
}

private struct PrayerTimeRow: View {
    let prayer: PrayerTimeDisplay

    var body: some View {
        HStack {
            Text(prayer.name)
                .fontWeight(prayer.isNext ? .semibold : .regular)

            Spacer()

            Text(prayer.time)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(prayer.isNext ? .primary : .secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(prayer.isNext ? Color.accentColor.opacity(0.12) : Color.clear)
    }
}
