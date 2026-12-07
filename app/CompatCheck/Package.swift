// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "CompatCheck",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "CompatData", targets: ["CompatData"]),
        .executable(name: "compat-check", targets: ["compat-check"]),
    ],
    targets: [
        .target(name: "CompatData"),
        .executableTarget(name: "compat-check", dependencies: ["CompatData"]),
        .testTarget(name: "CompatDataTests", dependencies: ["CompatData"], path: "Tests/CompatDataTests"),
    ]
)
