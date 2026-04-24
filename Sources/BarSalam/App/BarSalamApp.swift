import SwiftUI

@main
struct BarSalamApp: App {
    @NSApplicationDelegateAdaptor(BarSalamAppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
                .environmentObject(appDelegate.appState)
                .frame(width: 520, height: 560)
        }
    }
}
