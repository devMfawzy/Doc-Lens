// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "DocLensKit",
    platforms: [.iOS(.v27)],
    products: [
        .library(name: "DocumentCore", targets: ["DocumentCore"]),
        .library(name: "OnDeviceAI", targets: ["OnDeviceAI"]),
    ],
    targets: [
        .target(name: "DocumentCore"),
        .target(name: "OnDeviceAI", dependencies: ["DocumentCore"]),

        .testTarget(name: "OnDeviceAITests", dependencies: ["OnDeviceAI"]),
    ]
)
