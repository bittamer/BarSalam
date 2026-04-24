import Foundation

enum AppRuntimeEnvironment {
    static var isRunningFromAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension == "app"
    }
}
