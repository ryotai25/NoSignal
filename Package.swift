// swift-tools-version: 6.2
import PackageDescription

/// Stricter than the Swift 6 defaults, for every target of this package (not its dependencies)
let strict: [SwiftSetting] = [
    .treatAllWarnings(as: .error),
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("InternalImportsByDefault"),
    // Not strictMemorySafety: every call into the CoreGraphics C API would need an unsafe marker
]

let package = Package(
    name: "NoSignal",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "2.0.0"),
        .package(url: "https://github.com/dduan/TOMLDecoder", from: "0.4.5"),
    ],
    targets: [
        // Disconnect/connect core. Kept free of UI so the command line can call it too
        .target(name: "NoSignalCore", swiftSettings: strict),
        // Reads config.toml. Kept free of UI and of KeyboardShortcuts so it can be tested alone
        .target(name: "NoSignalConfig", dependencies: ["TOMLDecoder"], swiftSettings: strict),
        .executableTarget(
            name: "NoSignal",
            dependencies: ["NoSignalCore", "NoSignalConfig", "KeyboardShortcuts"],
            swiftSettings: strict
        ),
        .testTarget(name: "NoSignalCoreTests", dependencies: ["NoSignalCore"], swiftSettings: strict),
        .testTarget(name: "NoSignalConfigTests", dependencies: ["NoSignalConfig"], swiftSettings: strict),
    ]
)
