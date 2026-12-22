// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LamlemCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "LamlemCore", targets: ["LamlemCore"]),
        .library(name: "LamlemIntelligence", targets: ["LamlemIntelligence"])
    ],
    targets: [
        .target(name: "LamlemCore"),
        .executableTarget(name: "watch-demo", dependencies: ["LamlemCore"]),
        .target(name: "LamlemIntelligence", dependencies: ["LamlemCore"]),
        .testTarget(name: "LamlemCoreTests", dependencies: ["LamlemCore", "LamlemIntelligence"])
    ]
)
