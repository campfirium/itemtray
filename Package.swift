// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ItemTray",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ItemTrayCore"),
        .executableTarget(name: "ItemTray", dependencies: ["ItemTrayCore"]),
        .testTarget(name: "ItemTrayCoreTests", dependencies: ["ItemTrayCore"]),
    ]
)
