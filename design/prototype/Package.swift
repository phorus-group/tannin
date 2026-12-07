// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "TanninPrototype",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "TanninPrototype"
        ),
    ],
    swiftLanguageModes: [.v5]
)
