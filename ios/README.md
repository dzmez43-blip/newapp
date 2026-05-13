# ScrollVault — iOS

This directory holds the iOS app and its modular Swift packages.

## Generating the Xcode project

The `.xcodeproj` is **not committed**. It is regenerated from `project.yml`
by [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
cd ios
xcodegen generate
open ScrollVault.xcodeproj
```

## Layout

```
ios/
├── App/                       # Application target (composition root)
│   ├── Sources/               # ScrollVaultApp, RootView, AppRouter
│   └── Resources/             # Info.plist, xcconfig, asset catalog, entitlements
├── ShareExtension/            # Share-sheet target
├── Packages/
│   ├── Core/                  # Pure-Swift package (AppCore + AppServices). Linux-buildable.
│   ├── DesignSystem/          # Tokens + components
│   ├── Persistence/           # SwiftData stack (M1)
│   ├── SearchKit/             # Search index + ranking integration (M2)
│   ├── AppServicesLive/       # Firebase + RevenueCat implementations
│   └── Features/              # Onboarding, Capture, Vault, Search, Paywall, Settings
├── Package.swift              # iOS-only SwiftPM workspace (depends on Core via path)
└── project.yml                # XcodeGen spec
```

## Building from the command line

```bash
# Pure-Swift core (fast, runs on Linux too)
swift build --package-path Packages/Core
swift test  --package-path Packages/Core

# Whole iOS workspace (requires Xcode 16 / macOS)
xcodebuild -scheme ScrollVault -destination 'platform=iOS Simulator,name=iPhone 16' build
```

## Required local files

These are **gitignored** and must be added before the app will run:

1. `App/Resources/GoogleService-Info.plist` — Firebase project config.
2. `App/Resources/Secrets.xcconfig` — copy from `Secrets.xcconfig.example`
   and fill in the RevenueCat key.
3. (Optional) Update `App/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png`.

## Module dependency rules

- `AppCore`, `AppServices` — pure Swift, no Apple frameworks.
- `Features/*` — depend on `AppCore`, `AppServices`, `DesignSystem` only.
- `AppServicesLive`, `Persistence`, `SearchKit` — vendor SDKs live here.
- The `App` target is the only place that constructs `LiveServices.makeEnvironment()`.
