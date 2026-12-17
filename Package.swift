// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "aotearoa-national-health-index-with-swift",
    platforms: [.macOS(.v10_15), .iOS(.v13), .tvOS(.v13), .watchOS(.v6)],
    products: [
        .library(name: "PublicProjectsAotearoaNationalHealthIndex", targets: ["PublicProjectsAotearoaNationalHealthIndex"]),
    ],
    targets: [
        .target(name: "PublicProjectsAotearoaNationalHealthIndex", path: "implementations/swift/Sources/PublicProjectsAotearoaNationalHealthIndex"),
        .testTarget(name: "PublicProjectsAotearoaNationalHealthIndexTests", dependencies: ["PublicProjectsAotearoaNationalHealthIndex"], path: "implementations/swift/Tests/PublicProjectsAotearoaNationalHealthIndexTests"),
    ]
)
