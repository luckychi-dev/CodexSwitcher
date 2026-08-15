import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let store = AccountStore()
    private let menuBarState = MenuBarState()
    private var statusItem: NSStatusItem?
    private var statusPopover: NSPopover?
    private var localEventMonitor: Any?
    private var globalEventMonitor: Any?
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        debugLog("applicationDidFinishLaunching")
        ProcessInfo.processInfo.disableAutomaticTermination("CodexSwitcher stays available from the menu bar.")
        NSApp.setActivationPolicy(.regular)
        setupStatusItem()
        setupStatusPopover()
        setupMainMenu()
        refreshMenuBarAccounts()
        DispatchQueue.main.async {
            self.showManager()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        debugLog("applicationShouldHandleReopen visible=\(flag)")
        showManager()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            if let image = Bundle.main.image(forResource: "StatusIcon") {
                image.size = NSSize(width: 16, height: 16)
                image.isTemplate = true
                button.image = image
            }
            button.title = " Codex"
            button.target = self
            button.action = #selector(toggleStatusPopover)
        }
        statusItem = item
    }

    private func setupStatusPopover() {
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentSize = NSSize(width: 326, height: 540)
        popover.contentViewController = NSHostingController(
            rootView: MenuBarSwitcherView(
                store: store,
                state: menuBarState,
                openManager: { [weak self] in
                    self?.closeStatusPopover()
                    self?.showManager()
                },
                refresh: { [weak self] in
                    self?.refreshMenuBarAccounts()
                },
                switchProfile: { [weak self] in
                    self?.switchSelectedMenuBarProfile()
                },
                quit: { [weak self] in
                    self?.closeStatusPopover()
                    self?.quit()
                }
            )
        )
        statusPopover = popover
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "Open Manager", action: #selector(openManager), keyEquivalent: "o"))
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(NSMenuItem(title: "Quit CodexSwitcher", action: #selector(quit), keyEquivalent: "q"))
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(NSMenuItem(title: "Show Manager", action: #selector(openManager), keyEquivalent: "m"))
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)
        NSApp.mainMenu = mainMenu
    }

    private func refreshMenuBarAccounts() {
        store.reload(refreshUsage: false)
        let savedRows = store.rows.filter { !$0.isCurrentAuth }
        let selectedIsValid = savedRows.contains { $0.id == menuBarState.selectedProfileID }
        if !selectedIsValid {
            if savedRows.contains(where: { $0.id == store.activeProfile }) {
                menuBarState.selectedProfileID = store.activeProfile
            } else {
                menuBarState.selectedProfileID = savedRows.first?.id ?? ""
            }
        }
        statusItem?.button?.toolTip = store.activeProfile.isEmpty ? "Codex Accounts" : "Active: \(store.activeProfile)"
    }

    @objc private func openManager() {
        showManager()
    }

    @objc private func toggleStatusPopover() {
        guard let button = statusItem?.button, let statusPopover else { return }
        if statusPopover.isShown {
            closeStatusPopover()
            return
        }
        refreshMenuBarAccounts()
        statusPopover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        startPopoverEventMonitoring()
    }

    private func showManager() {
        debugLog("showManager start windowExists=\(window != nil)")
        if window == nil {
            let controller = NSHostingController(rootView: ManagerDashboardView(store: store))
            let newWindow = NSWindow(contentViewController: controller)
            newWindow.title = "CodexSwitcher"
            newWindow.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            newWindow.isReleasedWhenClosed = false
            newWindow.collectionBehavior = [.moveToActiveSpace]
            newWindow.level = .floating
            newWindow.minSize = NSSize(width: 1120, height: 640)
            let visibleFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 80, y: 80, width: 1200, height: 800)
            let frame = NSRect(
                x: visibleFrame.midX - 540,
                y: visibleFrame.midY - 360,
                width: 1080,
                height: 720
            )
            newWindow.setFrame(frame, display: true)
            window = newWindow
        }
        window?.makeKeyAndOrderFront(nil)
        window?.makeMain()
        window?.makeKey()
        window?.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            self.window?.level = .normal
        }
        debugLog("showManager end visible=\(window?.isVisible == true) frame=\(String(describing: window?.frame))")
    }

    private func switchSelectedMenuBarProfile() {
        let profile = menuBarState.selectedProfileID
        guard !profile.isEmpty, profile != store.activeProfile else { return }
        store.selectedID = profile
        store.loadSelected()
        store.switchSelected()
    }

    private func closeStatusPopover() {
        statusPopover?.performClose(nil)
        stopPopoverEventMonitoring()
    }

    private func startPopoverEventMonitoring() {
        stopPopoverEventMonitoring()

        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self, self.statusPopover?.isShown == true else { return event }
            let popoverWindow = self.statusPopover?.contentViewController?.view.window
            let statusButtonWindow = self.statusItem?.button?.window
            if event.window !== popoverWindow && event.window !== statusButtonWindow {
                self.closeStatusPopover()
            }
            return event
        }

        globalEventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.closeStatusPopover()
        }
    }

    private func stopPopoverEventMonitoring() {
        if let localEventMonitor {
            NSEvent.removeMonitor(localEventMonitor)
            self.localEventMonitor = nil
        }
        if let globalEventMonitor {
            NSEvent.removeMonitor(globalEventMonitor)
            self.globalEventMonitor = nil
        }
    }

    func popoverDidClose(_ notification: Notification) {
        stopPopoverEventMonitoring()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
