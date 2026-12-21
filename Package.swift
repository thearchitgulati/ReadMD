// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "ReadMD",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-markdown.git", from: "0.5.0"),
    ],
    targets: [
        .executableTarget(
            name: "ReadMD",
            dependencies: [.product(name: "Markdown", package: "swift-markdown")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "ReadMDTests",
            dependencies: ["ReadMD"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
