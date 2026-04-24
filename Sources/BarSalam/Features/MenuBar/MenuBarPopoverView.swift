import AppKit
import SwiftUI

struct MenuBarPopoverView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            nextPrayerSummary

            if appState.isLoading {
                ProgressView("Updating prayer times")
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else if appState.todaysPrayerTimes.isEmpty {
                EmptyPrayerTimesView()
            } else {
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
            }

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

            HStack(spacing: 6) {
                Label(appState.locationModeSummary, systemImage: "location")
                Text("•")
                Label(appState.sourceSummary, systemImage: "checkmark.seal")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            if let errorMessage = appState.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            if let cacheSummary = appState.cacheSummary {
                Label(cacheSummary, systemImage: appState.isShowingCachedSchedule ? "externaldrive" : "clock.arrow.circlepath")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var nextPrayerSummary: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Next prayer")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let nextPrayer = appState.nextPrayer {
                    Text(nextPrayer.name.displayName)
                        .font(.title2.weight(.semibold))
                } else {
                    Text("Unavailable")
                        .font(.title2.weight(.semibold))
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                if let nextPrayer = appState.nextPrayer {
                    Text(nextPrayer.date, style: .time)
                        .font(.title3.monospacedDigit())
                    Text(appState.countdownText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("--:--")
                        .font(.title3.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .background(Color.accentColor.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var footer: some View {
        HStack {
            if let lastUpdated = appState.lastUpdated {
                Text("\(appState.isShowingCachedSchedule ? "Cached" : "Updated") \(lastUpdated, style: .time)")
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

private struct EmptyPrayerTimesView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.title2)
                .foregroundStyle(.secondary)

            Text("No Prayer Times")
                .font(.headline)

            Text("Refresh or check location settings.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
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
