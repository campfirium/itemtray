// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ItemTray",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.1"),
    ],
    targets: [
        .target(name: "ItemTrayCore"),
        .executableTarget(
            name: "ItemTray",
            dependencies: ["ItemTrayCore", .product(name: "Sparkle", package: "Sparkle")],
            // The packaged app keeps Sparkle.framework in Contents/Frameworks.
            linkerSettings: [.unsafeFlags(
                ["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]),
        .testTarget(name: "ItemTrayCoreTests", dependencies: ["ItemTrayCore"]),
    ]
)
