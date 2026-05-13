// swift-tools-version: 6.0
import PackageDescription

// Core package: pure Swift only.
// No Apple-framework imports. Builds on Linux for fast CI feedback.
// Hosts the domain (AppCore), service protocols (AppServices), and their
// in-memory fakes used by tests and SwiftUI Previews.

let package = Package(
    name: "Core",
    products: [
        .library(name: "AppCore", targets: ["AppCore"]),
        .library(name: "AppServices", targets: ["AppServices"]),
    ],
    targets: [
        .target(
            name: "AppCore",
            path: "Sources/AppCore",
            swiftSettings: strictSettings()
        ),
        .target(
            name: "AppServices",
            dependencies: ["AppCore"],
            path: "Sources/AppServices",
            swiftSettings: strictSettings()
        ),
        .testTarget(
            name: "AppCoreTests",
            dependencies: ["AppCore"],
            path: "Tests/AppCoreTests",
            swiftSettings: strictSettings()
        ),
        .testTarget(
            name: "AppServicesTests",
            dependencies: ["AppServices"],
            path: "Tests/AppServicesTests",
            swiftSettings: strictSettings()
        ),
    ]
)

func strictSettings() -> [SwiftSetting] {
    // We deliberately do NOT enable `InternalImportsByDefault` here. It
    // requires marking every Foundation re-export (Date, URL, UUID, ...) as
    // `public import` and the noise outweighs the benefit for a domain
    // module. We keep the upcoming features that catch real bugs.
    [
        .enableUpcomingFeature("ExistentialAny"),
        .enableExperimentalFeature("StrictConcurrency"),
    ]
}
