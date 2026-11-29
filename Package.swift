// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Itemtray",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ItemtrayCore"),
        .executableTarget(name: "Itemtray", dependencies: ["ItemtrayCore"]),
        .testTarget(name: "ItemtrayCoreTests", dependencies: ["ItemtrayCore"]),
    ]
)
