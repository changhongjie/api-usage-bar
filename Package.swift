// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "APIUsageBar",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "APIUsageBar", targets: ["APIUsageBar"])
    ],
    targets: [
        .executableTarget(
            name: "APIUsageBar",
            path: "Sources/APIUsageBar"
        )
    ]
)
