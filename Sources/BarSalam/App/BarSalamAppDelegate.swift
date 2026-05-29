import AppKit
import Carbon.HIToolbox

@MainActor
final class BarSalamAppDelegate: NSObject, NSApplicationDelegate {
    let appState = AppState()
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusItemController = StatusItemController(appState: appState)
        registerURLHandler()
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

    private func registerURLHandler() {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    @objc
    private func handleGetURLEvent(
        _ event: NSAppleEventDescriptor,
        withReplyEvent replyEvent: NSAppleEventDescriptor
    ) {
        guard
            let urlString = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
            let url = URL(string: urlString)
        else {
            return
        }

        handleURL(url)
    }

    private func handleURL(_ url: URL) {
        guard let route = BarSalamURLRoute(url: url) else {
            return
        }

        statusItemController?.recoverStatusItem()
        NSApp.activate(ignoringOtherApps: true)

        switch route {
        case .open:
            break
        case .settings:
            SettingsWindowPresenter.shared.show(appState: appState)
        case .refresh:
            appState.refresh()
        }
    }
}
