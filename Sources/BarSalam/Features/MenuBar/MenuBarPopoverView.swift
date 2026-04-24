import AppKit
import SwiftUI

struct MenuBarPopoverView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            nextPrayerSummary
            prayerList

            footer
        }
        .padding(18)
        .background(.ultraThinMaterial)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Color.accentColor.opacity(0.16))
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
                .frame(width: 32, height: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text("BarSalam")
                        .font(.title3.weight(.semibold))

                    Text(appState.locationSummary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    appState.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 15, weight: .medium))
                }
                .buttonStyle(.plain)
                .frame(width: 30, height: 30)
                .background(.quaternary.opacity(0.5))
                .clipShape(Circle())
                .help("Refresh prayer times")
            }

            VStack(alignment: .leading, spacing: 5) {
                MetaLine(systemImage: "location", text: appState.locationModeSummary)
                MetaLine(systemImage: "checkmark.seal", text: appState.sourceSummary)
            }

            if let errorMessage = appState.errorMessage {
                StatusPill(systemImage: "exclamationmark.triangle", text: errorMessage, tint: .red)
            }

            if let cacheSummary = appState.cacheSummary {
                StatusPill(
                    systemImage: appState.isShowingCachedSchedule ? "externaldrive" : "clock.arrow.circlepath",
                    text: cacheSummary,
                    tint: .secondary
                )
            }
        }
    }

    private var nextPrayerSummary: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Next prayer")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                if let nextPrayer = appState.nextPrayer {
                    Text(nextPrayer.name.displayName)
                        .font(.system(size: 27, weight: .semibold))
                        .lineLimit(1)
                } else {
                    Text("Unavailable")
                        .font(.system(size: 24, weight: .semibold))
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                if let nextPrayer = appState.nextPrayer {
                    Text(nextPrayer.date, style: .time)
                        .font(.system(size: 27, weight: .semibold, design: .rounded).monospacedDigit())
                    Text(appState.countdownText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text("--:--")
                        .font(.system(size: 27, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background(
            LinearGradient(
                colors: [
                    Color.accentColor.opacity(0.20),
                    Color.accentColor.opacity(0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.accentColor.opacity(0.18), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    @ViewBuilder
    private var prayerList: some View {
        if appState.isLoading {
            HStack(spacing: 10) {
                ProgressView()
                    .controlSize(.small)
                Text("Updating prayer times")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(.background.opacity(0.55))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        } else if appState.todaysPrayerTimes.isEmpty {
            EmptyPrayerTimesView()
        } else {
            VStack(spacing: 0) {
                ForEach(appState.todaysPrayerTimes) { prayer in
                    PrayerTimeRow(prayer: prayer)

                    if prayer.id != appState.todaysPrayerTimes.last?.id {
                        Divider()
                            .padding(.leading, 42)
                    }
                }
            }
            .background(.background.opacity(0.72))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(.separator.opacity(0.45), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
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

            Button {
                SettingsWindowPresenter.shared.show(appState: appState)
            } label: {
                Image(systemName: "gearshape")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.borderless)
            .help("Settings")

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.borderless)
            .help("Quit BarSalam")
        }
    }
}

private struct MetaLine: View {
    var systemImage: String
    var text: String

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.tertiary)
                .frame(width: 15)

            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }
}

private struct StatusPill: View {
    var systemImage: String
    var text: String
    var tint: Color

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.caption)
            .foregroundStyle(tint)
            .lineLimit(2)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(tint.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 6))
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
        HStack(spacing: 12) {
            Image(systemName: symbolName)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(prayer.isNext ? Color.accentColor : Color.secondary.opacity(0.55))
                .frame(width: 18)

            Text(prayer.name)
                .font(.system(size: 15, weight: prayer.isNext ? .semibold : .regular))

            Spacer()

            Text(prayer.time)
                .font(.system(size: 16, weight: prayer.isNext ? .semibold : .medium, design: .rounded).monospacedDigit())
                .foregroundStyle(prayer.isNext ? .primary : .secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(prayer.isNext ? Color.accentColor.opacity(0.12) : Color.clear)
    }

    private var symbolName: String {
        switch prayer.name {
        case "Fajr":
            return "sunrise"
        case "Sunrise":
            return "sunrise.fill"
        case "Dhuhr":
            return "sun.max"
        case "Asr":
            return "sun.dust"
        case "Maghrib":
            return "sunset"
        case "Isha":
            return "moon.stars"
        default:
            return "circle"
        }
    }
}
