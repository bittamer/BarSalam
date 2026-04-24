import AppKit
import Combine
import SwiftUI

@MainActor
final class StatusItemController: NSObject {
    private let appState: AppState
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private var cancellables = Set<AnyCancellable>()
    private var wakeObserver: NSObjectProtocol?
    private var screensWakeObserver: NSObjectProtocol?
    private var screenParametersObserver: NSObjectProtocol?
    private var statusRestoreTask: Task<Void, Never>?

    init(appState: AppState) {
        self.appState = appState

        super.init()

        configurePopover()
        installStatusItem()
        observeAppState()
        observeSystemStatusBarChanges()
        updateStatusItem()
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.contentSize = NSSize(width: 360, height: 640)
        popover.contentViewController = NSHostingController(
            rootView: MenuBarPopoverView()
                .environmentObject(appState)
                .frame(width: 360)
        )
    }

    private func installStatusItem() {
        if let statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
        }

        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.statusItem = statusItem
        configureButton()
        updateStatusItem()
    }

    private func configureButton() {
        guard let button = statusItem?.button else {
            return
        }

        button.action = #selector(togglePopover)
        button.target = self
        button.image = NSImage(systemSymbolName: "moon.stars", accessibilityDescription: "BarSalam")
        button.image?.isTemplate = true
        button.toolTip = "BarSalam"
    }

    private func observeAppState() {
        appState.objectWillChange
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.updateStatusItem()
                }
            }
            .store(in: &cancellables)
    }

    private func observeSystemStatusBarChanges() {
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.restoreStatusItemAfterSystemWake()
            }
        }

        screensWakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.screensDidWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.restoreStatusItemAfterSystemWake()
            }
        }

        screenParametersObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.restoreStatusItemAfterSystemWake()
            }
        }
    }

    private func updateStatusItem() {
        guard let statusItem, let button = statusItem.button else {
            return
        }

        button.image = NSImage(systemSymbolName: "moon.stars", accessibilityDescription: "BarSalam")
        button.image?.isTemplate = true

        switch appState.displayMode {
        case .iconOnly:
            statusItem.length = NSStatusItem.squareLength
            button.imagePosition = .imageOnly
            button.title = ""
        case .nextPrayer, .countdown:
            statusItem.length = NSStatusItem.variableLength
            button.imagePosition = .imageLeft
            button.title = " \(appState.menuBarTitle)"
        }

        button.toolTip = appState.menuBarTitle.isEmpty ? "BarSalam" : appState.menuBarTitle
    }

    private func restoreStatusItemAfterSystemWake() {
        statusRestoreTask?.cancel()
        statusRestoreTask = Task { @MainActor [weak self] in
            guard let self else {
                return
            }

            popover.performClose(nil)
            installStatusItem()

            for delay in [1_000_000_000, 3_000_000_000] {
                try? await Task.sleep(nanoseconds: UInt64(delay))

                guard !Task.isCancelled else {
                    return
                }

                if statusItem?.button == nil {
                    installStatusItem()
                } else {
                    updateStatusItem()
                }
            }
        }
    }

    @objc
    private func togglePopover() {
        guard let button = statusItem?.button else {
            return
        }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
}
