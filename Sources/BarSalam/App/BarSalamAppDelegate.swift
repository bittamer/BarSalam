import AppKit

@MainActor
final class BarSalamAppDelegate: NSObject, NSApplicationDelegate {
    let appState = AppState()
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusItemController = StatusItemController(appState: appState)
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        statusItemController?.recoverStatusItem()
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        statusItemController?.recoverStatusItem()
        return false
    }
}
