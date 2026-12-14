import Carbon.HIToolbox
import Foundation
import TOMLDecoder

/// A global hotkey: one key plus modifiers. The key code is a macOS virtual key code,
/// which names a key position (the US layout's), not the character it types
public struct Hotkey: Equatable, Sendable, CustomStringConvertible {
    public struct Modifiers: OptionSet, Equatable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let control = Modifiers(rawValue: 1 << 0)
        public static let option = Modifiers(rawValue: 1 << 1)
        public static let shift = Modifiers(rawValue: 1 << 2)
        public static let command = Modifiers(rawValue: 1 << 3)
    }

    public let keyCode: Int
    public let modifiers: Modifiers

    public init(keyCode: Int, modifiers: Modifiers) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    public var description: String {
        var parts: [String] = []
        if modifiers.contains(.control) { parts.append("ctrl") }
        if modifiers.contains(.option) { parts.append("opt") }
        if modifiers.contains(.shift) { parts.append("shift") }
        if modifiers.contains(.command) { parts.append("cmd") }
        parts.append(Hotkey.keyNames.first { $0.value == keyCode }?.key ?? "key\(keyCode)")
        return parts.joined(separator: "+")
    }

    /// The Carbon modifier mask, as RegisterEventHotKey and CopySymbolicHotKeys use it
    public var carbonModifiers: Int {
        var mask = 0
        if modifiers.contains(.control) { mask |= controlKey }
        if modifiers.contains(.option) { mask |= optionKey }
        if modifiers.contains(.shift) { mask |= shiftKey }
        if modifiers.contains(.command) { mask |= cmdKey }
        return mask
    }

    /// Whether macOS has this as an enabled system shortcut (System Settings › Keyboard ›
    /// Keyboard Shortcuts). Other apps' hotkeys cannot be seen: macOS gives no way to ask
    public var isTakenBySystem: Bool {
        var unmanaged: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&unmanaged) == noErr,
              let list = unmanaged?.takeRetainedValue() as? [[String: Any]] else { return false }
        let mask = controlKey | optionKey | shiftKey | cmdKey
        return list.contains { entry in
            (entry[kHISymbolicHotKeyEnabled] as? Bool ?? false)
                && (entry[kHISymbolicHotKeyCode] as? Int) == keyCode
                && ((entry[kHISymbolicHotKeyModifiers] as? Int ?? 0) & mask) == carbonModifiers
        }
    }

    static let modifierNames: [String: Modifiers] = [
        "ctrl": .control, "control": .control, "⌃": .control,
        "opt": .option, "option": .option, "alt": .option, "⌥": .option,
        "shift": .shift, "⇧": .shift,
        "cmd": .command, "command": .command, "⌘": .command,
    ]

    /// Key names, lowercase. The first name listed for a code is the one description uses
    static let keyNamesInOrder: [(String, Int)] = {
        var names: [(String, Int)] = [
            ("a", kVK_ANSI_A), ("b", kVK_ANSI_B), ("c", kVK_ANSI_C), ("d", kVK_ANSI_D),
            ("e", kVK_ANSI_E), ("f", kVK_ANSI_F), ("g", kVK_ANSI_G), ("h", kVK_ANSI_H),
            ("i", kVK_ANSI_I), ("j", kVK_ANSI_J), ("k", kVK_ANSI_K), ("l", kVK_ANSI_L),
            ("m", kVK_ANSI_M), ("n", kVK_ANSI_N), ("o", kVK_ANSI_O), ("p", kVK_ANSI_P),
            ("q", kVK_ANSI_Q), ("r", kVK_ANSI_R), ("s", kVK_ANSI_S), ("t", kVK_ANSI_T),
            ("u", kVK_ANSI_U), ("v", kVK_ANSI_V), ("w", kVK_ANSI_W), ("x", kVK_ANSI_X),
            ("y", kVK_ANSI_Y), ("z", kVK_ANSI_Z),
            ("0", kVK_ANSI_0), ("1", kVK_ANSI_1), ("2", kVK_ANSI_2), ("3", kVK_ANSI_3),
            ("4", kVK_ANSI_4), ("5", kVK_ANSI_5), ("6", kVK_ANSI_6), ("7", kVK_ANSI_7),
            ("8", kVK_ANSI_8), ("9", kVK_ANSI_9),
            ("minus", kVK_ANSI_Minus), ("-", kVK_ANSI_Minus),
            ("equal", kVK_ANSI_Equal), ("=", kVK_ANSI_Equal),
            ("leftbracket", kVK_ANSI_LeftBracket), ("[", kVK_ANSI_LeftBracket),
            ("rightbracket", kVK_ANSI_RightBracket), ("]", kVK_ANSI_RightBracket),
            ("backslash", kVK_ANSI_Backslash), ("\\", kVK_ANSI_Backslash),
            ("semicolon", kVK_ANSI_Semicolon), (";", kVK_ANSI_Semicolon),
            ("quote", kVK_ANSI_Quote), ("'", kVK_ANSI_Quote),
            ("comma", kVK_ANSI_Comma), (",", kVK_ANSI_Comma),
            ("period", kVK_ANSI_Period), (".", kVK_ANSI_Period),
            ("slash", kVK_ANSI_Slash), ("/", kVK_ANSI_Slash),
            ("grave", kVK_ANSI_Grave), ("backtick", kVK_ANSI_Grave), ("`", kVK_ANSI_Grave),
            ("space", kVK_Space),
            ("return", kVK_Return), ("enter", kVK_Return),
            ("tab", kVK_Tab),
            ("escape", kVK_Escape), ("esc", kVK_Escape),
            ("delete", kVK_Delete), ("backspace", kVK_Delete),
            ("forwarddelete", kVK_ForwardDelete),
            ("left", kVK_LeftArrow), ("right", kVK_RightArrow),
            ("up", kVK_UpArrow), ("down", kVK_DownArrow),
            ("home", kVK_Home), ("end", kVK_End),
            ("pageup", kVK_PageUp), ("pagedown", kVK_PageDown),
        ]
        let functionKeys = [
            kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
            kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20,
        ]
        for (index, code) in functionKeys.enumerated() { names.append(("f\(index + 1)", code)) }
        return names
    }()

    static let keyNames: [String: Int] = Dictionary(keyNamesInOrder, uniquingKeysWith: { first, _ in first })

    static let functionKeyCodes: Set<Int> = Set(keyNamesInOrder.filter { $0.0.hasPrefix("f") && $0.0.count > 1 }.map(\.1))

    /// Parses "ctrl+opt+d". Case and spaces around "+" do not matter
    public static func parse(_ text: String) throws(ConfigError.Reason) -> Hotkey {
        let parts = text.split(separator: "+", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        if parts.contains(where: \.isEmpty) {
            throw .init("\"\(text)\" has an empty part. Write keys joined by +, like \"ctrl+opt+d\"")
        }
        var modifiers: Modifiers = []
        for part in parts.dropLast() {
            guard let modifier = modifierNames[part] else {
                if keyNames[part] != nil {
                    throw .init("\"\(text)\" has more than one key. Put the modifiers (ctrl, opt, shift, cmd) first and one key last")
                }
                throw .init("\"\(part)\" in \"\(text)\" is not a modifier. Use ctrl, opt, shift or cmd")
            }
            if modifiers.contains(modifier) {
                throw .init("\"\(text)\" names \"\(part)\" twice")
            }
            modifiers.insert(modifier)
        }
        let keyName = parts.last!
        guard let keyCode = keyNames[keyName] else {
            if modifierNames[keyName] != nil {
                throw .init("\"\(text)\" has no key, only modifiers. End it with a key, like \"ctrl+opt+d\"")
            }
            throw .init("\"\(keyName)\" in \"\(text)\" is not a key NoSignal knows. See the README for key names")
        }
        // A plain key without modifiers would swallow normal typing. Function keys are fine alone,
        // as are combinations that include ctrl, opt or cmd (shift alone only changes the letter)
        if !functionKeyCodes.contains(keyCode) && modifiers.subtracting(.shift).isEmpty {
            throw .init("\"\(text)\" needs ctrl, opt or cmd, or else it would take over normal typing")
        }
        return Hotkey(keyCode: keyCode, modifiers: modifiers)
    }
}

/// One problem in the settings file. line is nil when the problem is the file as a whole
public struct ConfigError: Error, Equatable, Sendable, CustomStringConvertible {
    public struct Reason: Error, Equatable, Sendable {
        public let message: String
        init(_ message: String) { self.message = message }
    }

    public let line: Int?
    public let message: String

    public init(line: Int?, message: String) {
        self.line = line
        self.message = message
    }

    public var description: String {
        line.map { "Line \($0): \(message)" } ?? message
    }
}

/// The settings a config.toml holds. nil means the file does not mention the setting,
/// so the Settings window keeps managing it
public struct Config: Equatable, Sendable {
    public enum Key: String, CaseIterable, Sendable {
        case disconnect
        case connect
        case launchAtLogin = "launch_at_login"
    }

    /// .some(nil) means the file sets the hotkey to none
    public var disconnect: Hotkey??
    public var connect: Hotkey??
    public var launchAtLogin: Bool?
    /// Every setting the file mentions, including ones whose value has an error.
    /// The Settings window does not let you change these
    public var managed: Set<Key> = []
    public var errors: [ConfigError] = []

    public init() {}

    /// Reads config.toml. It never throws: problems become entries in errors.
    /// A file that is not valid TOML applies nothing, as with any TOML reader, and gives one
    /// error for the first problem. In a valid file, a setting with a bad value is reported
    /// and the other settings still apply
    /// isTakenBySystem reports a hotkey macOS already uses, such as ⌘Space for Spotlight.
    /// Such a hotkey is an error and is not applied, as in the Settings window
    public static func parse(_ text: String, isTakenBySystem: (Hotkey) -> Bool = { _ in false }) -> Config {
        var config = Config()
        let table: TOMLTable
        do {
            table = try TOMLTable(source: text)
        } catch {
            config.errors.append(ConfigError(error))
            return config
        }

        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        func line(of key: String) -> Int? {
            if let line = table.line(of: key) { return line }
            // A table's errors carry no line, so find its [header] in the text
            return lines.firstIndex { $0.trimmingCharacters(in: .whitespaces).hasPrefix("[\(key)]") }.map { $0 + 1 }
        }
        for keyText in table.keys.sorted(by: { line(of: $0) ?? 0 < line(of: $1) ?? 0 }) {
            let line = line(of: keyText)
            func fail(_ message: String) { config.errors.append(ConfigError(line: line, message: message)) }

            guard let key = Key(rawValue: keyText) else {
                let known = Key.allCases.map(\.rawValue).joined(separator: ", ")
                if (try? table.table(forKey: keyText)) != nil {
                    fail("Tables like [\(keyText)] are not supported. Put every setting at the top level. Known settings: \(known)")
                } else {
                    fail("Unknown setting \"\(keyText)\". Known settings: \(known)")
                }
                continue
            }
            // Counted as managed even when its value has an error, so a typo in the value
            // does not quietly hand the setting back to the Settings window
            config.managed.insert(key)

            switch key {
            case .disconnect, .connect:
                guard let text = try? table.string(forKey: keyText) else {
                    fail("\(keyText) takes a hotkey in quotes, like \"ctrl+opt+d\", or \"\" for none")
                    continue
                }
                let trimmed = text.trimmingCharacters(in: .whitespaces)
                let hotkey: Hotkey?
                if trimmed.isEmpty || trimmed.lowercased() == "none" {
                    hotkey = nil
                } else {
                    do throws(ConfigError.Reason) {
                        hotkey = try Hotkey.parse(trimmed)
                        if let hotkey, isTakenBySystem(hotkey) {
                            throw .init("\(hotkey) is already a macOS shortcut. Pick another, or turn that one off in System Settings › Keyboard › Keyboard Shortcuts")
                        }
                    } catch {
                        fail(error.message)
                        continue
                    }
                }
                if key == .disconnect { config.disconnect = .some(hotkey) } else { config.connect = .some(hotkey) }
            case .launchAtLogin:
                guard let value = try? table.bool(forKey: keyText) else {
                    fail("launch_at_login takes true or false, without quotes")
                    continue
                }
                config.launchAtLogin = value
            }
        }

        if case .some(.some(let d)) = config.disconnect, case .some(.some(let c)) = config.connect, d == c {
            config.errors.append(ConfigError(line: line(of: Key.connect.rawValue),
                                             message: "connect uses the same hotkey as disconnect (\(c))"))
            config.connect = nil
        }
        return config
    }
}

extension ConfigError {
    /// TOMLDecoder writes "(Line 3) Message." Split off the line number
    init(_ error: TOMLError) {
        let text = error.description
        if let match = text.firstMatch(of: /^\(Line (\d+)\) (.*)$/) {
            self.init(line: Int(match.1), message: String(match.2))
        } else {
            self.init(line: nil, message: text)
        }
    }
}

extension TOMLTable {
    /// The line a top-level key is set on. TOMLDecoder does not expose it directly, but its
    /// type-mismatch errors carry it, so ask for the value as two types it cannot both be
    func line(of key: String) -> Int? {
        do { _ = try integer(forKey: key) } catch { if let line = ConfigError(error).line { return line } }
        do { _ = try string(forKey: key) } catch { if let line = ConfigError(error).line { return line } }
        return nil
    }
}
