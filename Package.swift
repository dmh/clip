// swift-tools-version: 6.0
// `ClipCore`: the logic without system calls, so its tests need no permission. `Clip`: the app around it.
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
