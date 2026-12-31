// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Actimo360",
    defaultLocalization: "en",
    platforms: [.iOS(.v15), .macOS(.v12)],
    products: [
        .library(name: "Actimo360", targets: ["Actimo360"]),
    ],
    targets: [
        .target(
            name: "Actimo360",
            resources: [
                .copy("Resources/actimo360_help_center.html"),
                .process("Resources/en.lproj"),
            ]
        ),
        .testTarget(name: "Actimo360Tests", dependencies: ["Actimo360"]),
    ]
)
