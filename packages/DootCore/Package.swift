// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DootCore",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "DootCore", targets: ["DootCore"])
    ],
    targets: [
        .target(name: "DootCore"),
        .testTarget(name: "DootCoreTests", dependencies: ["DootCore"]),
    ],
    swiftLanguageModes: [.v6]
)
