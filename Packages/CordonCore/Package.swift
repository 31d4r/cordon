// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "CordonCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "CordonCore", targets: ["CordonCore"]),
    ],
    targets: [
        .target(name: "CordonCore"),
        .testTarget(name: "CordonCoreTests", dependencies: ["CordonCore"]),
    ]
)
