// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "InventoryBots",
    platforms: [.macOS(.v26), .iOS(.v26)],
    targets: [
        .target(name: "BotCore", path: "App/Core"),
        .testTarget(name: "BotTests", dependencies: ["BotCore"], path: "Tests")
    ]
)
