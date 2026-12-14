// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NoSignal",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "2.0.0"),
        .package(url: "https://github.com/dduan/TOMLDecoder", from: "0.4.5"),
    ],
    targets: [
        // Disconnect/connect core. Kept free of UI so a CLI can call it later
        .target(name: "NoSignalCore"),
        // Reads config.toml. Kept free of UI and of KeyboardShortcuts so it can be tested alone
        .target(name: "NoSignalConfig", dependencies: ["TOMLDecoder"]),
        .executableTarget(
            name: "NoSignal",
            dependencies: ["NoSignalCore", "NoSignalConfig", "KeyboardShortcuts"]
        ),
        .testTarget(name: "NoSignalConfigTests", dependencies: ["NoSignalConfig"]),
    ]
)
