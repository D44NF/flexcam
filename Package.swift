// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FlexCam",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "FlexCam",
            path: "Sources/FlexCam"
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
