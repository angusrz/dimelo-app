// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Dimelo",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Dimelo", targets: ["Dimelo"]),
    ],
    targets: [
        .executableTarget(name: "Dimelo"),
    ],
    swiftLanguageModes: [.v5]
)
