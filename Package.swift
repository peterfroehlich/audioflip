// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AudioFlip",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "AudioFlip",
            path: "Sources/AudioFlip"
        )
    ]
)
