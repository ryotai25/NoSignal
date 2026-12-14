import AppKit
import Combine
import KeyboardShortcuts
import NoSignalConfig
import ServiceManagement

/// Reads config.toml at launch and whenever it changes, and applies it.
/// Without the file, NoSignal works from the Settings window alone, as before
@MainActor
final class ConfigStore: ObservableObject {
    enum State: Equatable {
        /// No file: the Settings window manages everything
        case absent
        /// The file exists, but cannot be read (for example, a symlink whose target is gone)
        case unreadable(String)
        case loaded(Config)
    }

    @Published private(set) var state: State = .absent

    let url: URL
    private var watcher: FileWatcher?

    init() {
        url = Self.configURL()
    }

    /// $XDG_CONFIG_HOME/nosignal/config.toml, or ~/.config/nosignal/config.toml.
    /// The development copy that make run builds reads nosignal-dev instead, so its
    /// hotkeys never fight the installed app's
    static func configURL() -> URL {
        let folder = (Bundle.main.bundleIdentifier ?? "").hasSuffix(".dev") ? "nosignal-dev" : "nosignal"
        let base: URL
        if let xdg = ProcessInfo.processInfo.environment["XDG_CONFIG_HOME"], xdg.hasPrefix("/") {
            base = URL(fileURLWithPath: xdg, isDirectory: true)
        } else {
            base = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".config", isDirectory: true)
        }
        return base.appendingPathComponent(folder, isDirectory: true).appendingPathComponent("config.toml")
    }

    func start() {
        reload()
        watcher = FileWatcher(url: url) { [weak self] in self?.reload() }
    }

    var config: Config? {
        if case .loaded(let config) = state { return config }
        return nil
    }

    func manages(_ key: Config.Key) -> Bool {
        config?.managed.contains(key) ?? false
    }

    /// Problems to show the user: the file as a whole, or each line with an error
    var problems: [String] {
        switch state {
        case .absent: []
        case .unreadable(let message): [message]
        case .loaded(let config): config.errors.map(\.description)
        }
    }

    func reload() {
        let newState = Self.read(url)
        // Apply before publishing, so the Settings window reads the login item status after the change
        if case .loaded(let config) = newState { apply(config) }
        let changed = newState != state
        state = newState
        if changed {
            for problem in problems { NSLog("NoSignal: %@: %@", url.path, problem) }
        }
    }

    private static func read(_ url: URL) -> State {
        // lstat, not stat: a symlink whose target is missing still counts as a file
        // the user meant to have, and is reported rather than ignored
        var info = stat()
        guard lstat(url.path, &info) == 0 else { return .absent }
        do {
            let data = try Data(contentsOf: url)
            guard let text = String(data: data, encoding: .utf8) else {
                return .unreadable("config.toml is not UTF-8 text")
            }
            return .loaded(Config.parse(text, isTakenBySystem: \.isTakenBySystem))
        } catch {
            if let target = try? FileManager.default.destinationOfSymbolicLink(atPath: url.path),
               !FileManager.default.fileExists(atPath: url.path) {
                return .unreadable("config.toml is a symlink to \(target), which does not exist")
            }
            return .unreadable("Cannot read config.toml: \(error.localizedDescription)")
        }
    }

    /// Changes only what differs, so reloading the same file does nothing
    private func apply(_ config: Config) {
        if case .some(let hotkey) = config.disconnect { set(hotkey, for: .disconnectAll) }
        if case .some(let hotkey) = config.connect { set(hotkey, for: .connectAll) }
        if let launchAtLogin = config.launchAtLogin { LoginItem.set(launchAtLogin, openSettingsIfBlocked: false) }
    }

    private func set(_ hotkey: Hotkey?, for name: KeyboardShortcuts.Name) {
        let shortcut = hotkey.map(\.shortcut)
        if KeyboardShortcuts.getShortcut(for: name) != shortcut {
            KeyboardShortcuts.setShortcut(shortcut, for: name)
        }
    }
}

extension Hotkey {
    var shortcut: KeyboardShortcuts.Shortcut {
        var flags: NSEvent.ModifierFlags = []
        if modifiers.contains(.control) { flags.insert(.control) }
        if modifiers.contains(.option) { flags.insert(.option) }
        if modifiers.contains(.shift) { flags.insert(.shift) }
        if modifiers.contains(.command) { flags.insert(.command) }
        return KeyboardShortcuts.Shortcut(KeyboardShortcuts.Key(rawValue: keyCode), modifiers: flags)
    }
}

enum LoginItem {
    /// .requiresApproval means the item is registered but switched off in
    /// System Settings, so NoSignal counts it as on and the user is sent there
    static var isOn: Bool {
        let status = SMAppService.mainApp.status
        return status == .enabled || status == .requiresApproval
    }

    static var needsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    static func set(_ enabled: Bool, openSettingsIfBlocked: Bool) {
        guard enabled != isOn else { return }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("NoSignal: %@", String(describing: error))
        }
        if enabled && openSettingsIfBlocked && needsApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }
}

/// Calls onChange (debounced) when the file at url may have changed: it is edited, created,
/// deleted or replaced, or, when it is a symlink, when the symlink or the file it points
/// to is. Editors and chezmoi often replace a file rather than write into it, so the
/// folders are watched too, and the watches are set up again after every change
@MainActor
final class FileWatcher {
    private let url: URL
    private let onChange: @MainActor () -> Void
    private var sources: [any DispatchSourceFileSystemObject] = []
    private var pending: DispatchWorkItem?

    init(url: URL, onChange: @escaping @MainActor () -> Void) {
        self.url = url
        self.onChange = onChange
        rewatch()
    }

    private func rewatch() {
        sources.forEach { $0.cancel() }
        sources = []
        var paths: [String] = []
        // The folder that holds config.toml, or its nearest existing parent while it is missing
        var folder = url.deletingLastPathComponent()
        while !FileManager.default.fileExists(atPath: folder.path) && folder.pathComponents.count > 1 {
            folder = folder.deletingLastPathComponent()
        }
        paths.append(folder.path)
        // The file itself, and every symlink hop with the folder it lives in
        var current = url
        for _ in 0..<16 {
            paths.append(current.path)
            guard let destination = try? FileManager.default.destinationOfSymbolicLink(atPath: current.path) else { break }
            current = URL(fileURLWithPath: destination, relativeTo: current.deletingLastPathComponent()).standardizedFileURL
            paths.append(current.deletingLastPathComponent().path)
        }
        for path in Set(paths) { watch(path) }
    }

    private func watch(_ path: String) {
        // Opening a symlink follows it, which is what we want for the last hop;
        // earlier hops are covered by watching the folder they live in
        let fd = open(path, O_EVTONLY)
        guard fd >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd, eventMask: [.write, .extend, .delete, .rename, .attrib, .link, .revoke], queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.scheduleReload() }
        }
        source.setCancelHandler { close(fd) }
        source.resume()
        sources.append(source)
    }

    /// Waits a moment so a save that deletes and recreates the file is read once, complete
    private func scheduleReload() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.rewatch()
                self.onChange()
            }
        }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }
}
