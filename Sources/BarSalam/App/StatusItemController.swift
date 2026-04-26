import AppKit
import Combine
import SwiftUI

@MainActor
final class StatusItemController: NSObject {
    private let appState: AppState
    private var iconStatusItem: NSStatusItem?
    private var textStatusItem: NSStatusItem?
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
        scheduleStatusItemRecoveryChecks()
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
        if let iconStatusItem {
            NSStatusBar.system.removeStatusItem(iconStatusItem)
        }

        if let textStatusItem {
            NSStatusBar.system.removeStatusItem(textStatusItem)
        }

        let iconStatusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let textStatusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        iconStatusItem.isVisible = true
        textStatusItem.isVisible = false
        self.iconStatusItem = iconStatusItem
        self.textStatusItem = textStatusItem
        configureButton(for: iconStatusItem)
        configureButton(for: textStatusItem)
        updateStatusItem()
    }

    private func configureButton(for statusItem: NSStatusItem) {
        guard let button = statusItem.button else {
            return
        }

        button.action = #selector(togglePopover)
        button.target = self
        button.toolTip = "BarSalam"
    }

    private func observeAppState() {
        appState.objectWillChange
            .sink { [weak self] _ in
                Task { @MainActor in
                    await Task.yield()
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

    func recoverStatusItem() {
        restoreStatusItemAfterSystemWake()
    }

    private func updateStatusItem() {
        guard
            let iconStatusItem,
            let textStatusItem,
            let iconButton = iconStatusItem.button,
            let textButton = textStatusItem.button
        else {
            installStatusItem()
            return
        }

        iconStatusItem.isVisible = true
        iconStatusItem.length = NSStatusItem.squareLength
        iconButton.image = nil
        iconButton.imagePosition = .noImage
        iconButton.isHidden = false
        iconButton.title = "☾"
        iconButton.font = NSFont.monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .medium)
        iconButton.toolTip = appState.menuBarTitle.isEmpty ? "BarSalam" : "BarSalam - \(appState.menuBarTitle)"

        textStatusItem.length = NSStatusItem.variableLength
        textButton.image = nil
        textButton.imagePosition = .noImage
        textButton.isHidden = false
        textButton.font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)

        switch appState.displayMode {
        case .iconOnly:
            textStatusItem.isVisible = false
            textButton.title = ""
        case .nextPrayer, .countdown:
            textStatusItem.isVisible = true
            textButton.title = appState.menuBarTitle
        }

        textButton.toolTip = appState.menuBarTitle.isEmpty ? "BarSalam" : "BarSalam - \(appState.menuBarTitle)"
    }

    private func scheduleStatusItemRecoveryChecks() {
        for delay in [500_000_000, 2_000_000_000] {
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(delay))

                if self?.iconStatusItem?.button == nil {
                    self?.installStatusItem()
                } else {
                    self?.updateStatusItem()
                }
            }
        }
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

                if iconStatusItem?.button == nil {
                    installStatusItem()
                } else {
                    updateStatusItem()
                }
            }
        }
    }

    @objc
    private func togglePopover() {
        guard let button = iconStatusItem?.button ?? textStatusItem?.button else {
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
