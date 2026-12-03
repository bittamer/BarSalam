import BarSalamCore
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Form {
            Section("Display") {
                Picker("Menu bar", selection: $appState.displayMode) {
                    ForEach(MenuBarDisplayMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Location") {
                Picker("Mode", selection: $appState.locationMode) {
                    ForEach(LocationMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                TextField("City", text: $appState.manualCity)
                    .disabled(appState.locationMode == .automatic)
                    .onSubmit {
                        appState.refreshLocation()
                    }

                TextField("Country code", text: $appState.manualCountryCode)
                    .disabled(appState.locationMode == .automatic)
                    .onSubmit {
                        appState.refreshLocation()
                    }

                LabeledContent("Permission", value: appState.locationPermissionSummary)
                LabeledContent("Current", value: appState.locationSummary)

                Button {
                    appState.refreshLocation()
                } label: {
                    Label("Update Location", systemImage: "location.circle")
                }
            }

            Section("Source") {
                Picker("Source", selection: $appState.sourceSelection) {
                    ForEach(PrayerSourceSelection.allCases) { source in
                        Text(source.displayName).tag(source)
                    }
                }

                LabeledContent("Active", value: appState.sourceSummary)
                LabeledContent("Cache", value: appState.cacheSummary ?? "Fresh after next successful refresh")
            }

            Section("Notifications") {
                Toggle("Prayer reminders", isOn: $appState.notificationsEnabled)

                LabeledContent("Permission", value: appState.notificationPermissionSummary)
                LabeledContent("Schedule", value: appState.notificationScheduleSummary)

                ForEach(PrayerName.allCases) { prayerName in
                    NotificationPreferenceRow(prayerName: prayerName)
                        .environmentObject(appState)
                        .disabled(!appState.notificationsEnabled)
                }
            }

            Section("Startup") {
                Toggle("Launch at login", isOn: $appState.launchAtLoginEnabled)
                LabeledContent("Status", value: appState.launchAtLoginSummary)
                LabeledContent("Lifecycle", value: appState.lifecycleSummary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

private struct NotificationPreferenceRow: View {
    @EnvironmentObject private var appState: AppState
    let prayerName: PrayerName

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
            GridRow {
                Text(prayerName.displayName)
                    .frame(minWidth: 72, alignment: .leading)

                Toggle(
                    "At time",
                    isOn: Binding(
                        get: {
                            appState.notificationPreference(for: prayerName).notifyAtTime
                        },
                        set: { enabled in
                            appState.setNotifyAtTime(enabled, for: prayerName)
                        }
                    )
                )

                Toggle(
                    "10 min before",
                    isOn: Binding(
                        get: {
                            appState.notificationPreference(for: prayerName)
                                .beforeOffsetsMinutes
                                .contains(10)
                        },
                        set: { enabled in
                            appState.setTenMinuteReminder(enabled, for: prayerName)
                        }
                    )
                )
            }
        }
    }
}
