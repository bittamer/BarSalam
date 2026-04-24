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
                LabeledContent("Mode", value: "Automatic location planned")
                LabeledContent("Current", value: appState.locationSummary)
            }

            Section("Source") {
                LabeledContent("Selected", value: appState.sourceSummary)
                Text("Provider selection arrives in Phase 3.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Notifications") {
                Toggle("Prayer reminders", isOn: .constant(false))
                    .disabled(true)
                Text("Notification preferences arrive in Phase 6.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}
