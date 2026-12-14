import AppKit
import Combine
import KeyboardShortcuts
import NoSignalCore
import SwiftUI

extension KeyboardShortcuts.Name {
    static let disconnectAll = Self("disconnectAll")
    static let connectAll = Self("connectAll")
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    /// "NoSignal", or "NoSignal Dev" for the development copy that make run builds
    private let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "NoSignal"
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private let config = ConfigStore()
    private var configSubscription: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        // Items are enabled by hand, so Connect All and Disconnect All can be dimmed
        // when there is nothing for them to do
        menu.autoenablesItems = false
        menu.delegate = self
        statusItem.menu = menu

        // The icon gets a warning badge while config.toml has problems
        configSubscription = config.$state.sink { [weak self] _ in
            DispatchQueue.main.async { self?.updateIcon() }
        }
        config.start()
        updateIcon()

        KeyboardShortcuts.onKeyUp(for: .disconnectAll) { [weak self] in self?.run { try Displays.disconnectAll() } }
        KeyboardShortcuts.onKeyUp(for: .connectAll) { [weak self] in self?.run { try Displays.connectAll() } }

        // open NoSignal.app --args --settings opens the Settings window at launch
        if CommandLine.arguments.contains("--settings") { showSettings() }

        // Remember the names of connected external displays before any of them is disconnected
        _ = Displays.externals()
    }

    // Opening NoSignal again while it runs (from Finder, Spotlight, a launcher, or
    // open -a NoSignal) shows the Settings window. With the menu bar icon hidden in
    // System Settings, this is the only way in, and the window has a Quit button
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    private func updateIcon() {
        let symbol = config.problems.isEmpty ? "display" : "display.trianglebadge.exclamationmark"
        statusItem.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: appName)
    }

    private func run(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            NSLog("NoSignal: %@", String(describing: error))
            NSSound.beep()
        }
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let problems = config.problems
        if !problems.isEmpty {
            menu.addItem(withTitle: "config.toml has problems:", action: nil, keyEquivalent: "").isEnabled = false
            for problem in problems {
                let item = NSMenuItem(title: problem, action: nil, keyEquivalent: "")
                item.image = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: nil)
                item.isEnabled = false
                menu.addItem(item)
            }
            addItem(to: menu, "Open config.toml", #selector(openConfig))
            menu.addItem(.separator())
        }
        let displays = Displays.externals()
        if displays.isEmpty {
            menu.addItem(withTitle: "No External Displays", action: nil, keyEquivalent: "").isEnabled = false
        }
        for display in displays {
            let item = NSMenuItem(title: display.name, action: #selector(toggleDisplay(_:)), keyEquivalent: "")
            item.target = self
            item.tag = Int(display.id)
            item.state = display.isConnected ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())
        addItem(to: menu, "Disconnect All", #selector(disconnectAll), shortcut: .disconnectAll,
                enabled: displays.contains { $0.isConnected })
        addItem(to: menu, "Connect All", #selector(connectAll), shortcut: .connectAll,
                enabled: displays.contains { !$0.isConnected })
        menu.addItem(.separator())
        addItem(to: menu, "Settings…", #selector(showSettings), key: ",")
        menu.addItem(withTitle: "Quit \(appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    private func addItem(to menu: NSMenu, _ title: String, _ action: Selector, key: String = "",
                         shortcut: KeyboardShortcuts.Name? = nil, enabled: Bool = true) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        item.isEnabled = enabled
        if let shortcut { item.setShortcut(for: shortcut) }
        menu.addItem(item)
    }

    // A menu item's action runs after the menu closes. Reconfiguring displays moves the
    // menu bar, so wait one more run loop turn before switching
    @objc private func toggleDisplay(_ sender: NSMenuItem) {
        let id = CGDirectDisplayID(sender.tag)
        let connect = sender.state == .off
        DispatchQueue.main.async { self.run { try Displays.setConnected(connect, ids: [id]) } }
    }

    @objc private func disconnectAll() {
        DispatchQueue.main.async { self.run { try Displays.disconnectAll() } }
    }

    @objc private func connectAll() {
        DispatchQueue.main.async { self.run { try Displays.connectAll() } }
    }

    @objc private func openConfig() {
        NSWorkspace.shared.open(config.url)
    }

    // MARK: - Settings window

    @objc private func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(store: config)))
            window.title = "\(appName) Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}
