import AppKit

// To add a CLI later, check CommandLine.arguments here, call NoSignalCore directly,
// and exit without starting NSApplication
let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
NSApplication.shared.run()
