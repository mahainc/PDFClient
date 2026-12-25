// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "PDFClient",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .singleTargetLibrary("PDFClient"),
        .singleTargetLibrary("PDFClientLive"),
        .singleTargetLibrary("PDFClientUI"),
    ],
    dependencies: [
        .package(
            url: "https://github.com/pointfreeco/swift-composable-architecture.git",
            from: "1.25.5"
        )
    ],
    targets: [
        .target(
            name: "PDFClient",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
            ]
        ),
        .target(
            name: "PDFClientLive",
            dependencies: [
                .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
                "PDFClient",
            ]
        ),
        .target(
            name: "PDFClientUI"
        ),
        .testTarget(
            name: "PDFClientTests",
            dependencies: [
                "PDFClient",
                "PDFClientLive",
                "PDFClientUI",
            ]
        ),
    ]
)

extension Product {
    static func singleTargetLibrary(_ name: String) -> Product {
        .library(name: name, targets: [name])
    }
}
