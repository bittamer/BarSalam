// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BarSalam",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "BarSalamCore",
            targets: ["BarSalamCore"]
        ),
        .executable(
            name: "BarSalam",
            targets: ["BarSalam"]
        )
    ],
    targets: [
        .target(
            name: "BarSalamCore"
        ),
        .executableTarget(
            name: "BarSalam",
            dependencies: ["BarSalamCore"]
        ),
        .testTarget(
            name: "BarSalamCoreTests",
            dependencies: ["BarSalamCore"]
        ),
        .testTarget(
            name: "BarSalamTests",
            dependencies: ["BarSalam"]
        )
    ]
)
