// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Doot",
    platforms: [.macOS("27.0")],
    dependencies: [
        .package(path: "../../packages/DootCore"),
        // Pinned; keep in step with project.yml.
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", exact: "3.1.0"),
    ],
    targets: [
        .executableTarget(
            name: "Doot",
            dependencies: ["DootCore", "KeyboardShortcuts"],
            exclude: ["Resources"],
            swiftSettings: [
                // Keep in step with SWIFT_DEFAULT_ACTOR_ISOLATION in project.yml.
                .defaultIsolation(MainActor.self)
            ],
            linkerSettings: [
                // Embed Info.plist so the unbundled `make run` binary has a bundle ID.
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "Sources/Doot/Resources/Info.plist",
                ])
            ]
        ),
        // The app's own mapping to SwiftData (TodoItem ↔ TaskRecord), with an
        // in-memory store. The rules are tested in DootCore.
        .testTarget(
            name: "DootTests",
            dependencies: ["Doot", "DootCore"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
    ],
    swiftLanguageModes: [.v6]
)
