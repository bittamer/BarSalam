import AppKit
import Foundation

@MainActor
final class AppLifecycleObserver {
    private let onRefreshNeeded: @MainActor () -> Void
    private var wakeObserver: NSObjectProtocol?
    private var dayChangedObserver: NSObjectProtocol?
    private var dayCheckTimer: Timer?
    private var lastObservedDay = Calendar.current.startOfDay(for: Date())

    init(onRefreshNeeded: @escaping @MainActor () -> Void) {
        self.onRefreshNeeded = onRefreshNeeded
    }

    func start() {
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleRefreshTrigger()
            }
        }

        dayChangedObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleRefreshTrigger()
            }
        }

        dayCheckTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshIfDayChanged()
            }
        }
    }

    func stop() {
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
        }

        if let dayChangedObserver {
            NotificationCenter.default.removeObserver(dayChangedObserver)
        }

        dayCheckTimer?.invalidate()
        wakeObserver = nil
        dayChangedObserver = nil
        dayCheckTimer = nil
    }

    private func handleRefreshTrigger() {
        refreshIfDayChanged()
        onRefreshNeeded()
    }

    private func refreshIfDayChanged() {
        let today = Calendar.current.startOfDay(for: Date())

        guard today != lastObservedDay else {
            return
        }

        lastObservedDay = today
        onRefreshNeeded()
    }
}
