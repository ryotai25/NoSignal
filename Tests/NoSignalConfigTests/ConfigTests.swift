import Carbon.HIToolbox
import NoSignalConfig
import Testing

@Test func readsTheExample() {
    let config = Config.parse("""
        # NoSignal
        disconnect = "ctrl+opt+d"   # disconnect all
        connect = 'Control + Option + C'
        launch_at_login = true
        """)
    #expect(config.errors.isEmpty)
    #expect(config.disconnect == .some(Hotkey(keyCode: kVK_ANSI_D, modifiers: [.control, .option])))
    #expect(config.connect == .some(Hotkey(keyCode: kVK_ANSI_C, modifiers: [.control, .option])))
    #expect(config.launchAtLogin == true)
    #expect(config.managed == [.disconnect, .connect, .launchAtLogin])
}

@Test func emptyAndNoneClearAHotkey() {
    let config = Config.parse("disconnect = \"\"\nconnect = \"none\"")
    #expect(config.errors.isEmpty)
    #expect(config.disconnect == .some(nil))
    #expect(config.connect == .some(nil))
}

@Test func leftOutSettingsStayUnmanaged() {
    let config = Config.parse("launch_at_login = false\n")
    #expect(config.managed == [.launchAtLogin])
    #expect(config.disconnect == nil)
    #expect(config.connect == nil)
}

@Test func keyNames() throws {
    #expect(try Hotkey.parse("cmd+shift+f12") == Hotkey(keyCode: kVK_F12, modifiers: [.command, .shift]))
    #expect(try Hotkey.parse("f5") == Hotkey(keyCode: kVK_F5, modifiers: []))
    #expect(try Hotkey.parse("⌃+⌥+left") == Hotkey(keyCode: kVK_LeftArrow, modifiers: [.control, .option]))
    #expect(try Hotkey.parse("alt+,") == Hotkey(keyCode: kVK_ANSI_Comma, modifiers: [.option]))
    #expect(Hotkey(keyCode: kVK_ANSI_D, modifiers: [.option, .control]).description == "ctrl+opt+d")
}

@Test func badValuesAreReportedAndTheRestStillApplies() {
    let config = Config.parse("""
        disconnect = "ctrl+opr+d"
        connect = "ctrl+opt+c"
        launch_at_login = "yes"
        disconect = "ctrl+opt+x"
        [hotkeys]
        a = 1
        """)
    #expect(config.errors.map(\.line) == [1, 3, 4, 5])
    #expect(config.errors[0].message.contains("\"opr\""))
    #expect(config.errors[2].message.contains("Known settings"))
    #expect(config.errors[3].message.contains("[hotkeys]"))
    #expect(config.disconnect == nil)
    #expect(config.connect == .some(Hotkey(keyCode: kVK_ANSI_C, modifiers: [.control, .option])))
    // A setting with a bad value is still the file's, so the Settings window stays locked
    #expect(config.managed == [.disconnect, .connect, .launchAtLogin])
}

@Test func invalidTOMLAppliesNothing() {
    let config = Config.parse("""
        connect = "ctrl+opt+c"
        disconnect = "ctrl+opt+d
        """)
    #expect(config.errors.count == 1)
    #expect(config.errors.first?.line == 2)
    #expect(config.connect == nil)
    #expect(config.managed.isEmpty)
}

@Test func duplicateKeyIsInvalidTOML() {
    let config = Config.parse("connect = \"ctrl+opt+c\"\nconnect = \"ctrl+opt+v\"")
    #expect(config.errors.first?.line == 2)
    #expect(config.connect == nil)
}

@Test(arguments: [
    "disconnect = \"d\"",
    "disconnect = \"shift+d\"",
    "disconnect = \"ctrl+opt\"",
    "disconnect = \"ctrl+d+e\"",
    "disconnect = \"ctrl++d\"",
    "disconnect = \"ctrl+ctrl+d\"",
    "disconnect = 1",
    "disconnect = true",
    "launch_at_login = yes",
    "launch_at_login = \"true\"",
])
func rejectsValue(_ line: String) {
    let config = Config.parse("# comment\n" + line)
    #expect(config.errors.count == 1)
    #expect(config.errors.first?.line == 2)
    #expect(config.disconnect == nil)
    #expect(config.launchAtLogin == nil)
    #expect(config.managed.count == 1)
}

@Test(arguments: [
    "disconnect = ctrl+opt+d",
    "disconnect = \"ctrl+opt+d",
    "disconnect = \"ctrl+opt+d\" extra",
    "disconnect",
    "disconnect =",
])
func rejectsSyntax(_ line: String) {
    let config = Config.parse(line)
    #expect(config.errors.count == 1)
    #expect(config.errors.first?.line == 1)
    #expect(config.managed.isEmpty)
}

@Test func sameHotkeyTwice() {
    let config = Config.parse("disconnect = \"ctrl+opt+d\"\nconnect = \"opt+ctrl+d\"")
    #expect(config.errors.map(\.line) == [2])
    #expect(config.connect == nil)
}

@Test func systemShortcutsAreRefused() {
    let taken = Hotkey(keyCode: kVK_Space, modifiers: [.command])
    let config = Config.parse("disconnect = \"cmd+space\"\nconnect = \"ctrl+opt+c\"") { $0 == taken }
    #expect(config.errors.map(\.line) == [1])
    #expect(config.errors.first?.message.contains("macOS shortcut") == true)
    #expect(config.disconnect == nil)
    #expect(config.connect != nil)
}

@Test func systemCheck() {
    #expect(Hotkey(keyCode: kVK_Space, modifiers: [.command, .control]).carbonModifiers == cmdKey | controlKey)
    // No Mac ships a shortcut on all four modifiers plus J
    #expect(Hotkey(keyCode: kVK_ANSI_J, modifiers: [.control, .option, .shift, .command]).isTakenBySystem == false)
}
