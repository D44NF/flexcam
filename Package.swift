// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FlexCam",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "FlexCam",
            path: "Sources/FlexCam",
            // FoundationModels only exists on macOS 26 and later; weak linking keeps macOS 14 and 15 launching.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-weak_framework", "-Xlinker", "FoundationModels"])]
        ),
        .testTarget(
            name: "FlexCamTests",
            dependencies: ["FlexCam"],
            path: "Tests/FlexCamTests"
        ),
    ],
    // AVFoundation delegate callbacks hop across queues; Swift 5 mode keeps that pragmatic.
    swiftLanguageModes: [.v5]
)
