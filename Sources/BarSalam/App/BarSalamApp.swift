import SwiftUI

@main
struct BarSalamApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        MenuBarExtra {
            MenuBarPopoverView()
                .environmentObject(appState)
                .frame(width: 360)
        } label: {
            Label(appState.menuBarTitle, systemImage: "moon.stars")
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(appState)
                .frame(width: 520, height: 560)
        }
    }
}
