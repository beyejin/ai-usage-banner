// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "AIUsageBanner",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .library(name: "AIUsageKit", targets: ["AIUsageKit"]),
        .executable(name: "AIUsageBanner", targets: ["AIUsageBanner"]),
    ],
    targets: [
        .target(name: "AIUsageKit"),
        .executableTarget(
            name: "AIUsageBanner",
            dependencies: ["AIUsageKit"]),
        .testTarget(
            name: "AIUsageKitTests",
            dependencies: ["AIUsageKit"]),
        .testTarget(
            name: "AIUsageBannerTests",
            dependencies: ["AIUsageBanner", "AIUsageKit"]),
    ]
)
