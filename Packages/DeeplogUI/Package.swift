// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DeeplogUI",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "DeeplogUI", targets: ["DeeplogUI"]),
    ],
    dependencies: [
        .package(path: "../DeeplogCore"),
    ],
    targets: [
        .target(
            name: "DeeplogUI",
            dependencies: [.product(name: "DeeplogCore", package: "DeeplogCore")]
        ),
    ]
)
