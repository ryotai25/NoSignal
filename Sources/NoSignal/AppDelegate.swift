import AppKit
import KeyboardShortcuts
import NoSignalCore
import SwiftUI

extension KeyboardShortcuts.Name {
    static let disconnectAll = Self("disconnectAll")
    static let connectAll = Self("connectAll")
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "display", accessibilityDescription: "NoSignal")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        KeyboardShortcuts.onKeyUp(for: .disconnectAll) { [weak self] in self?.run { try Displays.disconnectAll() } }
        KeyboardShortcuts.onKeyUp(for: .connectAll) { [weak self] in self?.run { try Displays.connectAll() } }

        // Remember the names of connected external displays before any of them is disconnected
        _ = Displays.externals()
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
        let displays = Displays.externals()
        if displays.isEmpty {
            menu.addItem(withTitle: "No External Displays", action: nil, keyEquivalent: "")
        }
        for display in displays {
            let item = NSMenuItem(title: display.name, action: #selector(toggleDisplay(_:)), keyEquivalent: "")
            item.target = self
            item.tag = Int(display.id)
            item.state = display.isConnected ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())
        addItem(to: menu, "Disconnect All", #selector(disconnectAll), shortcut: .disconnectAll)
        addItem(to: menu, "Connect All", #selector(connectAll), shortcut: .connectAll)
        menu.addItem(.separator())
        addItem(to: menu, "Settings…", #selector(showSettings), key: ",")
        menu.addItem(withTitle: "Quit NoSignal", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    private func addItem(to menu: NSMenu, _ title: String, _ action: Selector, key: String = "",
                         shortcut: KeyboardShortcuts.Name? = nil) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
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

    // MARK: - Settings window

    @objc private func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            window.title = "NoSignal Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}
