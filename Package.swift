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
        .library(
            name: "BarSalamShared",
            targets: ["BarSalamShared"]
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
        .target(
            name: "BarSalamShared",
            dependencies: ["BarSalamCore"]
        ),
        .executableTarget(
            name: "BarSalam",
            dependencies: [
                "BarSalamCore",
                "BarSalamShared"
            ]
        ),
        .testTarget(
            name: "BarSalamCoreTests",
            dependencies: ["BarSalamCore"]
        ),
        .testTarget(
            name: "BarSalamSharedTests",
            dependencies: [
                "BarSalamCore",
                "BarSalamShared"
            ]
        ),
        .testTarget(
            name: "BarSalamTests",
            dependencies: [
                "BarSalam",
                "BarSalamShared"
            ]
        )
    ]
)
