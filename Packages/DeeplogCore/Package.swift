// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DeeplogCore",
    products: [
        .library(name: "DeeplogCore", targets: ["DeeplogCore"]),
    ],
    targets: [
        .target(name: "DeeplogCore"),
        .testTarget(name: "DeeplogCoreTests", dependencies: ["DeeplogCore"]),
    ]
)
