// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SignalFusionKit",
    platforms: [
        .watchOS(.v9),
        .iOS(.v16),
    ],
    products: [
        .library(
            name: "SignalFusionKit",
            targets: ["SignalFusionKit"]
        ),
    ],
    targets: [
        .target(
            name: "SignalFusionKit",
            dependencies: []
        ),
        .testTarget(
            name: "SignalFusionKitTests",
            dependencies: ["SignalFusionKit"]
        ),
    ]
)
