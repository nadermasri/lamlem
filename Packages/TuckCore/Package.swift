// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TuckCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "TuckCore", targets: ["TuckCore"]),
        .library(name: "TuckIntelligence", targets: ["TuckIntelligence"])
    ],
    targets: [
        .target(name: "TuckCore"),
        .executableTarget(name: "watch-demo", dependencies: ["TuckCore"]),
        .target(name: "TuckIntelligence", dependencies: ["TuckCore"]),
        .testTarget(name: "TuckCoreTests", dependencies: ["TuckCore", "TuckIntelligence"])
    ]
)
