import AppKit

@main
enum BarSalamApp {
    @MainActor
    private static var appDelegate: BarSalamAppDelegate?

    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = BarSalamAppDelegate()

        appDelegate = delegate
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.finishLaunching()
        app.run()
    }
}
