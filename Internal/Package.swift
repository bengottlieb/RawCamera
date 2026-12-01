// swift-tools-version: 6.3

import PackageDescription

// macOS is declared only so `swift test` can run the pure Bayer-format tests on the host;
// the app itself is iOS only.
let package = Package(
    name: "Internal",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "RawCameraKit", targets: ["RawCameraKit"]),
    ],
    dependencies: [
        .package(url: "https://github.com/ios-tooling/Suite", from: "1.4.22"),
        .package(url: "https://github.com/ios-tooling/Achtung", from: "0.5.4"),
        .package(url: "https://github.com/ios-tooling/Chronicle", from: "0.0.28"),
        .package(url: "https://github.com/ios-tooling/SharedSettings", from: "1.0.8"),
    ],
    targets: [
        .target(
            name: "RawCameraKit",
            dependencies: [
                .product(name: "Suite", package: "suite"),
                .product(name: "Achtung", package: "achtung"),
                .product(name: "Chronicle", package: "chronicle"),
                .product(name: "SharedSettings", package: "SharedSettings"),
            ]
        ),
        .testTarget(
            name: "RawCameraKitTests",
            dependencies: ["RawCameraKit"]
        ),
    ]
)
