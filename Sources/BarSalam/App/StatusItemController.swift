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
        scheduleStatusItemRecoveryChecks()
        updateStatusItem()
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.animates = false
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
        statusItem.isVisible = true
        self.statusItem = statusItem
        configureButton(for: statusItem)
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
        appState.menuBarNeedsUpdate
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

    func recoverStatusItem() {
        restoreStatusItemAfterSystemWake()
    }

    func refreshStatusItemPresence() {
        guard ensureStatusItemInstalled() else {
            return
        }

        updateStatusItem()
    }

    private func updateStatusItem() {
        guard ensureStatusItemInstalled(), let statusItem, let button = statusItem.button else {
            return
        }

        statusItem.isVisible = true
        button.image = nil
        button.imagePosition = .noImage
        button.isHidden = false
        button.title = appState.compactMenuBarTitle
        button.font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .medium)

        switch appState.displayMode {
        case .iconOnly:
            statusItem.length = NSStatusItem.squareLength
        case .nextPrayer, .countdown:
            statusItem.length = max(64, button.attributedTitle.size().width + 16)
        }

        button.toolTip = appState.menuBarTitle.isEmpty ? "BarSalam" : "BarSalam - \(appState.menuBarTitle)"
    }

    private func scheduleStatusItemRecoveryChecks() {
        for delay in [500_000_000, 2_000_000_000] {
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(delay))
                self?.refreshStatusItemPresence()
            }
        }
    }

    private func ensureStatusItemInstalled() -> Bool {
        if statusItem?.button != nil {
            return true
        }

        installStatusItem()
        return statusItem?.button != nil
    }

    private func restoreStatusItemAfterSystemWake() {
        statusRestoreTask?.cancel()
        statusRestoreTask = Task { @MainActor [weak self] in
            guard let self else {
                return
            }

            popover.performClose(nil)
            installStatusItem()
            updateStatusItem()

            for delay in [1_000_000_000, 3_000_000_000] {
                try? await Task.sleep(nanoseconds: UInt64(delay))

                guard !Task.isCancelled else {
                    return
                }

                refreshStatusItemPresence()
            }
        }
    }

    @objc
    private func togglePopover() {
        guard ensureStatusItemInstalled(), let button = statusItem?.button else {
            return
        }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            positionPopoverWindow(near: button)

            Task { @MainActor [weak self, weak button] in
                await Task.yield()

                guard let self, let button else {
                    return
                }

                positionPopoverWindow(near: button)
            }
        }
    }

    private func positionPopoverWindow(near button: NSStatusBarButton) {
        guard
            let buttonWindow = button.window,
            let popoverWindow = popover.contentViewController?.view.window
        else {
            return
        }

        let buttonFrame = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = buttonWindow.screen
            ?? NSScreen.screens.first { $0.frame.intersects(buttonFrame) }
            ?? NSScreen.main
        let screenFrame = screen?.visibleFrame ?? screen?.frame ?? buttonFrame
        let popoverFrame = popoverWindow.frame
        let edgeInset: CGFloat = 8
        let statusItemGap: CGFloat = 6

        let minimumX = screenFrame.minX + edgeInset
        let maximumX = screenFrame.maxX - popoverFrame.width - edgeInset
        let proposedX = buttonFrame.midX - popoverFrame.width / 2
        let x = min(max(proposedX, minimumX), maximumX)
        let proposedY = buttonFrame.minY - popoverFrame.height - statusItemGap
        let y = max(proposedY, screenFrame.minY + edgeInset)

        popoverWindow.setFrameOrigin(NSPoint(x: x, y: y))
    }

}
