import Carbon.HIToolbox
import Foundation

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

    /// Reads the subset of TOML NoSignal needs: top-level key = value lines, where a value is
    /// a string ("..." or '...') or true/false, and # comments. It never throws: each problem
    /// becomes an entry in errors, and every line without a problem still applies
    public static func parse(_ text: String) -> Config {
        var config = Config()
        var seen: [Key: Int] = [:]
        // TOML treats \r\n as a line break; split on both
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").split(separator: "\n", omittingEmptySubsequences: false)
        for (index, rawLine) in lines.enumerated() {
            let lineNumber = index + 1
            func fail(_ message: String) { config.errors.append(ConfigError(line: lineNumber, message: message)) }

            var scanner = LineScanner(String(rawLine))
            scanner.skipSpaces()
            if scanner.atEndOrComment { continue }
            if scanner.peek == "[" {
                fail("Tables like [\(scanner.rest.dropFirst().prefix { $0 != "]" })] are not supported. Put every setting at the top level")
                continue
            }
            let keyText = scanner.take { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" }
            if keyText.isEmpty {
                fail("Expected a setting name, like disconnect = \"ctrl+opt+d\"")
                continue
            }
            scanner.skipSpaces()
            guard scanner.peek == "=" else {
                fail("Expected = after \(keyText)")
                continue
            }
            scanner.advance()
            scanner.skipSpaces()

            let value: Value
            do throws(ConfigError.Reason) {
                value = try scanner.value()
                scanner.skipSpaces()
                if !scanner.atEndOrComment {
                    throw .init("Unexpected text after the value: \(scanner.rest)")
                }
            } catch {
                // Still count the setting as managed, so a typo in its value does not
                // quietly hand it back to the Settings window
                if let key = Key(rawValue: keyText) { config.managed.insert(key) }
                fail(error.message)
                continue
            }

            guard let key = Key(rawValue: keyText) else {
                let known = Key.allCases.map(\.rawValue).joined(separator: ", ")
                fail("Unknown setting \"\(keyText)\". Known settings: \(known)")
                continue
            }
            if let first = seen[key] {
                fail("\(keyText) is already set on line \(first)")
                continue
            }
            seen[key] = lineNumber
            config.managed.insert(key)

            switch (key, value) {
            case (.disconnect, .string(let s)), (.connect, .string(let s)):
                let trimmed = s.trimmingCharacters(in: .whitespaces)
                let hotkey: Hotkey?
                if trimmed.isEmpty || trimmed.lowercased() == "none" {
                    hotkey = nil
                } else {
                    do throws(ConfigError.Reason) {
                        hotkey = try Hotkey.parse(trimmed)
                    } catch {
                        fail(error.message)
                        continue
                    }
                }
                if key == .disconnect { config.disconnect = .some(hotkey) } else { config.connect = .some(hotkey) }
            case (.launchAtLogin, .bool(let b)):
                config.launchAtLogin = b
            case (.disconnect, .bool), (.connect, .bool):
                fail("\(keyText) takes a hotkey in quotes, like \"ctrl+opt+d\", or \"\" for none")
            case (.launchAtLogin, .string):
                fail("launch_at_login takes true or false, without quotes")
            }
        }

        if case .some(.some(let d)) = config.disconnect, case .some(.some(let c)) = config.connect, d == c {
            config.errors.append(ConfigError(line: seen[.connect], message: "connect uses the same hotkey as disconnect (\(c))"))
            config.connect = nil
        }
        return config
    }
}

enum Value {
    case string(String)
    case bool(Bool)
}

struct LineScanner {
    private let chars: [Character]
    private var index = 0

    init(_ line: String) { chars = Array(line) }

    var peek: Character? { index < chars.count ? chars[index] : nil }
    var rest: String { String(chars[index...]) }
    var atEndOrComment: Bool { peek == nil || peek == "#" }

    mutating func advance() { index += 1 }

    mutating func skipSpaces() {
        while let c = peek, c == " " || c == "\t" { advance() }
    }

    mutating func take(while predicate: (Character) -> Bool) -> String {
        let start = index
        while let c = peek, predicate(c) { advance() }
        return String(chars[start..<index])
    }

    mutating func value() throws(ConfigError.Reason) -> Value {
        switch peek {
        case "\"":
            advance()
            return .string(try basicString())
        case "'":
            advance()
            let body = take { $0 != "'" }
            guard peek == "'" else { throw .init("The string is missing its closing '") }
            advance()
            return .string(body)
        case nil, "#":
            throw .init("Missing value after =")
        default:
            let word = take { !$0.isWhitespace && $0 != "#" }
            switch word {
            case "true": return .bool(true)
            case "false": return .bool(false)
            default: throw .init("\(word) is not a value NoSignal reads. Put hotkeys in quotes (\"ctrl+opt+d\") and write true or false for switches")
            }
        }
    }

    private mutating func basicString() throws(ConfigError.Reason) -> String {
        var result = ""
        while let c = peek {
            advance()
            switch c {
            case "\"":
                return result
            case "\\":
                guard let escaped = peek else { break }
                advance()
                switch escaped {
                case "\\": result.append("\\")
                case "\"": result.append("\"")
                case "t": result.append("\t")
                case "n": result.append("\n")
                default: throw .init("\\\(escaped) is not an escape NoSignal reads. Write a backslash key as \"\\\\\" or 'ctrl+opt+\\'")
                }
            default:
                result.append(c)
            }
        }
        throw .init("The string is missing its closing \"")
    }
}
