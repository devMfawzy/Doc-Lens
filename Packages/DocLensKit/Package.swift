// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "DocLensKit",
    platforms: [.iOS(.v27)],
    products: [
        .library(name: "DocumentCore", targets: ["DocumentCore"]),
    ],
    targets: [
        .target(name: "DocumentCore"),
    ]
)
