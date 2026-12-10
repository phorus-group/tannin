// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "tannin",
    platforms: [.macOS("27.0")],
    products: [
        .library(name: "TanninKit", targets: ["TanninKit"]),
        .executable(name: "tannin", targets: ["tannin"]),
        .executable(name: "TanninApp", targets: ["TanninApp"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.5.0"),
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.0"),
        .package(path: "CompatCheck"),
    ],
    targets: [
        .target(
            name: "TanninKit",
            dependencies: [.product(name: "CompatData", package: "CompatCheck")],
            path: "Sources/TanninKit",
            swiftSettings: [.enableUpcomingFeature("StrictConcurrency")]),
        .executableTarget(
            name: "tannin",
            dependencies: ["TanninKit", .product(name: "ArgumentParser", package: "swift-argument-parser")],
            path: "Sources/tannin"),
        .executableTarget(
            name: "TanninApp",
            dependencies: ["TanninKit", .product(name: "Sparkle", package: "Sparkle")],
            path: "Sources/TanninApp",
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]),
        .target(name: "TestIsolation", path: "Tests/TestIsolation"),
        .testTarget(name: "TanninKitTests", dependencies: ["TanninKit", "TestIsolation"], path: "Tests/TanninKitTests"),
        .testTarget(name: "TanninAppTests", dependencies: ["TanninApp", "TanninKit", "TestIsolation"], path: "Tests/TanninAppTests"),
    ]
)
