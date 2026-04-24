// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BarSalam",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "BarSalam",
            targets: ["BarSalam"]
        )
    ],
    targets: [
        .executableTarget(
            name: "BarSalam"
        )
    ]
)
