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

@Test func badLinesAreReportedAndTheRestStillApplies() {
    let config = Config.parse("""
        disconnect = "ctrl+opr+d"
        connect = "ctrl+opt+c"
        launch_at_login = "yes"
        disconect = "ctrl+opt+x"
        [hotkeys]
        connect = "ctrl+opt+v"
        """)
    #expect(config.errors.map(\.line) == [1, 3, 4, 5, 6])
    #expect(config.errors[0].message.contains("\"opr\""))
    #expect(config.errors[2].message.contains("Known settings"))
    #expect(config.errors[4].message.contains("already set on line 2"))
    #expect(config.disconnect == nil)
    #expect(config.connect == .some(Hotkey(keyCode: kVK_ANSI_C, modifiers: [.control, .option])))
    // A setting with a bad value is still the file's, so the Settings window stays locked
    #expect(config.managed == [.disconnect, .connect, .launchAtLogin])
}

@Test(arguments: [
    "disconnect = \"d\"",
    "disconnect = \"shift+d\"",
    "disconnect = \"ctrl+opt\"",
    "disconnect = \"ctrl+d+e\"",
    "disconnect = \"ctrl++d\"",
    "disconnect = \"ctrl+ctrl+d\"",
    "disconnect = ctrl+opt+d",
    "disconnect = \"ctrl+opt+d",
    "disconnect = \"ctrl+opt+d\" extra",
    "disconnect",
    "disconnect =",
    "launch_at_login = yes",
])
func rejects(_ line: String) {
    let config = Config.parse(line)
    #expect(config.errors.count == 1)
    #expect(config.errors.first?.line == 1)
    #expect(config.disconnect == nil)
}

@Test func sameHotkeyTwice() {
    let config = Config.parse("disconnect = \"ctrl+opt+d\"\nconnect = \"opt+ctrl+d\"")
    #expect(config.errors.map(\.line) == [2])
    #expect(config.connect == nil)
}
