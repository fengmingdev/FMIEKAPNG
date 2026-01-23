// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FMIEKAPNG",
    platforms: [
        .iOS(.v13),
        .macOS(.v10_15)
    ],
    products: [
        .library(
            name: "FMIEKAPNG",
            targets: ["FMIEKAPNG"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/onevcat/APNGKit", from: "2.3.0")
    ],
    targets: [
        .target(
            name: "FMIEKAPNG",
            dependencies: [
                .product(name: "APNGKit", package: "apngkit")
            ],
            path: "Sources"
        ),
        .testTarget(
            name: "FMIEKAPNGTests",
            dependencies: ["FMIEKAPNG"],
            path: "Tests"
        )
    ]
)