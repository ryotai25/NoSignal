import CoreGraphics
import Foundation
import NoSignalCore

/// Runs the app's executable as a command line tool:
/// /Applications/NoSignal.app/Contents/MacOS/NoSignal list
enum CLI {
    static let commands: Set<String> = ["list", "disconnect", "connect", "help", "-h", "--help"]

    private static let usage = """
        Usage: NoSignal <command> [display ...]

        Commands:
          list                      List external displays: ID, whether connected, and name
          disconnect [display ...]  Disconnect the given displays, or all external displays
          connect [display ...]     Connect the given displays, or all external displays

        A display is its ID or its name as list shows it. Names are matched ignoring case.
        Exits 1 when a display is not found or the change is refused or fails.
        """

    static func run(_ arguments: [String]) -> Int32 {
        guard let command = arguments.first else { return fail(usage, code: 2) }
        let names = Array(arguments.dropFirst())
        switch command {
        case "list":
            guard names.isEmpty else { return fail(usage, code: 2) }
            for display in Displays.externals() {
                print("\(display.id)\t\(display.isConnected ? "connected" : "disconnected")\t\(display.name)")
            }
            return 0
        case "disconnect", "connect":
            let connect = command == "connect"
            let displays = Displays.externals()
            var ids: [CGDirectDisplayID] = []
            if names.isEmpty {
                ids = displays.filter { $0.isConnected != connect }.map(\.id)
            } else {
                for name in names {
                    let matches = displays.filter {
                        String($0.id) == name || $0.name.caseInsensitiveCompare(name) == .orderedSame
                    }
                    guard matches.count == 1 else {
                        return fail(matches.isEmpty ? "No external display named “\(name)”. See NoSignal list"
                            : "More than one display is named “\(name)”. Use its ID from NoSignal list")
                    }
                    if matches[0].isConnected != connect { ids.append(matches[0].id) }
                }
            }
            do {
                try Displays.setConnected(connect, ids: ids)
                return 0
            } catch DisplayError.builtinUnavailable {
                return fail("Refused: the built-in display is not in use, or a built-in display was given")
            } catch {
                return fail("Failed: \(error)")
            }
        default:
            print(usage)
            return 0
        }
    }

    private static func fail(_ message: String, code: Int32 = 1) -> Int32 {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        return code
    }
}
