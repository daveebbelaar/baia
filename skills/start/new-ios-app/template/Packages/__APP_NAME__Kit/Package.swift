// swift-tools-version: 6.2
// Rules and data logic with no UI. The app links it; `swift test` runs its
// tests on the Mac in seconds, with no simulator.
import PackageDescription

let package = Package(
    name: "__APP_NAME__Kit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "__APP_NAME__Kit", targets: ["__APP_NAME__Kit"]),
    ],
    targets: [
        .target(name: "__APP_NAME__Kit"),
        .testTarget(name: "__APP_NAME__KitTests", dependencies: ["__APP_NAME__Kit"]),
    ]
)
