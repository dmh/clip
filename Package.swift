// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Clip",
    platforms: [.macOS("26.0")],
    targets: [
        .target(name: "ClipCore"),
        .executableTarget(name: "Clip", dependencies: ["ClipCore"]),
        .testTarget(name: "ClipCoreTests", dependencies: ["ClipCore"]),
        .testTarget(name: "ClipTests", dependencies: ["Clip", "ClipCore"]),
    ]
)
