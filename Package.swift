// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "StillHere",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "StillHere", targets: ["StillHere"]),
        .executable(name: "stillhere-check", targets: ["stillhere-check"]),
    ],
    targets: [
        .target(
            name: "StillHereCore",
            linkerSettings: [
                .linkedFramework("ApplicationServices"),
                .linkedFramework("IOKit"),
                .linkedFramework("AppKit"),
                .linkedFramework("ImageIO"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .executableTarget(name: "StillHere", dependencies: ["StillHereCore"]),
        .executableTarget(name: "stillhere-check", dependencies: ["StillHereCore"]),
        .testTarget(name: "StillHereCoreTests", dependencies: ["StillHereCore"], resources: [.copy("Fixtures")]),
    ],
    swiftLanguageModes: [.v5]
)
