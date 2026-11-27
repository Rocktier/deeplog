// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DeeplogData",
    products: [
        .library(name: "DeeplogData", targets: ["DeeplogData"]),
    ],
    dependencies: [
        .package(path: "../DeeplogCore"),
    ],
    targets: [
        .target(
            name: "DeeplogData",
            dependencies: [.product(name: "DeeplogCore", package: "DeeplogCore")]
        ),
        .testTarget(
            name: "DeeplogDataTests",
            dependencies: ["DeeplogData"]
        ),
    ]
)
