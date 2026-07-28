// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CodexMonitor",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "CodexMonitor", targets: ["CodexMonitorApp"])
    ],
    targets: [
        .target(name: "CodexMonitorCore"),
        .executableTarget(
            name: "CodexMonitorApp",
            dependencies: ["CodexMonitorCore"]
        ),
        .testTarget(
            name: "CodexMonitorCoreTests",
            dependencies: ["CodexMonitorCore"]
        )
    ]
)
