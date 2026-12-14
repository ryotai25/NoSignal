// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NoSignal",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "2.0.0"),
    ],
    targets: [
        // Disconnect/connect core. Kept free of UI so a CLI can call it later
        .target(name: "NoSignalCore"),
        .executableTarget(
            name: "NoSignal",
            dependencies: ["NoSignalCore", "KeyboardShortcuts"]
        ),
    ]
)
