// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Americano",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "Americano"),
        .testTarget(name: "AmericanoTests", dependencies: ["Americano"]),
    ]
)
