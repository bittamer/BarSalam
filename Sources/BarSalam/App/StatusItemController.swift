import AppKit
import Combine
import SwiftUI

@MainActor
final class StatusItemController: NSObject {
    private let appState: AppState
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private var cancellables = Set<AnyCancellable>()

    init(appState: AppState) {
        self.appState = appState
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        super.init()

        configurePopover()
        configureButton()
        observeAppState()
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

    private func configureButton() {
        guard let button = statusItem.button else {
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

    private func updateStatusItem() {
        guard let button = statusItem.button else {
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

    @objc
    private func togglePopover() {
        guard let button = statusItem.button else {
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
