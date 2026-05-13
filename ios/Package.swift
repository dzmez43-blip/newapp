// swift-tools-version: 6.0
import PackageDescription

// iOS workspace package.
// Pulls in the platform-coupled modules (DesignSystem, Persistence, SearchKit,
// AppServicesLive, all Features) and their third-party dependencies.
//
// The pure-Swift Core package is included by path so it can be developed and
// tested on Linux without macOS or Xcode.

let package = Package(
    name: "ScrollVault",
    defaultLocalization: "en",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "DesignSystem",     targets: ["DesignSystem"]),
        .library(name: "Persistence",      targets: ["Persistence"]),
        .library(name: "SearchKit",        targets: ["SearchKit"]),
        .library(name: "AppServicesLive",  targets: ["AppServicesLive"]),
        .library(name: "OnboardingFeature", targets: ["OnboardingFeature"]),
        .library(name: "CaptureFeature",   targets: ["CaptureFeature"]),
        .library(name: "VaultFeature",     targets: ["VaultFeature"]),
        .library(name: "SearchFeature",    targets: ["SearchFeature"]),
        .library(name: "PaywallFeature",   targets: ["PaywallFeature"]),
        .library(name: "SettingsFeature",  targets: ["SettingsFeature"]),
    ],
    dependencies: [
        .package(path: "Packages/Core"),
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git",          from: "11.0.0"),
        .package(url: "https://github.com/RevenueCat/purchases-ios.git",           from: "5.0.0"),
        .package(url: "https://github.com/apple/swift-collections.git",            from: "1.1.0"),
    ],
    targets: [
        // -- Design --------------------------------------------------------
        .target(
            name: "DesignSystem",
            path: "Packages/DesignSystem/Sources",
            resources: [.process("Resources")]
        ),

        // -- Persistence ---------------------------------------------------
        .target(
            name: "Persistence",
            dependencies: [
                .product(name: "AppCore", package: "Core"),
                .product(name: "AppServices", package: "Core"),
            ],
            path: "Packages/Persistence/Sources"
        ),

        // -- Search --------------------------------------------------------
        .target(
            name: "SearchKit",
            dependencies: [
                .product(name: "AppCore", package: "Core"),
                .product(name: "AppServices", package: "Core"),
                .product(name: "Collections", package: "swift-collections"),
            ],
            path: "Packages/SearchKit/Sources"
        ),

        // -- Live services -------------------------------------------------
        .target(
            name: "AppServicesLive",
            dependencies: [
                .product(name: "AppCore", package: "Core"),
                .product(name: "AppServices", package: "Core"),
                .product(name: "FirebaseAuth",       package: "firebase-ios-sdk"),
                .product(name: "FirebaseFirestore",  package: "firebase-ios-sdk"),
                .product(name: "FirebaseStorage",    package: "firebase-ios-sdk"),
                .product(name: "FirebaseFunctions",  package: "firebase-ios-sdk"),
                .product(name: "FirebaseAnalytics",  package: "firebase-ios-sdk"),
                .product(name: "FirebaseCrashlytics", package: "firebase-ios-sdk"),
                .product(name: "FirebaseAppCheck",   package: "firebase-ios-sdk"),
                .product(name: "RevenueCat",         package: "purchases-ios"),
            ],
            path: "Packages/AppServicesLive/Sources"
        ),

        // -- Features ------------------------------------------------------
        .target(
            name: "OnboardingFeature",
            dependencies: [
                .product(name: "AppCore", package: "Core"),
                .product(name: "AppServices", package: "Core"),
                "DesignSystem",
            ],
            path: "Packages/Features/OnboardingFeature/Sources"
        ),
        .target(
            name: "CaptureFeature",
            dependencies: [
                .product(name: "AppCore", package: "Core"),
                .product(name: "AppServices", package: "Core"),
                "DesignSystem",
            ],
            path: "Packages/Features/CaptureFeature/Sources"
        ),
        .target(
            name: "VaultFeature",
            dependencies: [
                .product(name: "AppCore", package: "Core"),
                .product(name: "AppServices", package: "Core"),
                "DesignSystem",
            ],
            path: "Packages/Features/VaultFeature/Sources"
        ),
        .target(
            name: "SearchFeature",
            dependencies: [
                .product(name: "AppCore", package: "Core"),
                .product(name: "AppServices", package: "Core"),
                "DesignSystem",
            ],
            path: "Packages/Features/SearchFeature/Sources"
        ),
        .target(
            name: "PaywallFeature",
            dependencies: [
                .product(name: "AppCore", package: "Core"),
                .product(name: "AppServices", package: "Core"),
                "DesignSystem",
            ],
            path: "Packages/Features/PaywallFeature/Sources"
        ),
        .target(
            name: "SettingsFeature",
            dependencies: [
                .product(name: "AppCore", package: "Core"),
                .product(name: "AppServices", package: "Core"),
                "DesignSystem",
            ],
            path: "Packages/Features/SettingsFeature/Sources"
        ),
    ]
)
