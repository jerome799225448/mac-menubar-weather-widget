// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WeatherBar",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .executable(name: "WeatherBar", targets: ["WeatherBar"])
    ],
    targets: [
        .executableTarget(
            name: "WeatherBar",
            path: "Sources/WeatherBar"
        ),
        .testTarget(
            name: "WeatherBarTests",
            dependencies: ["WeatherBar"],
            path: "Tests/WeatherBarTests"
        )
    ]
)
