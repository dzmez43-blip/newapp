# Lumen

A daily journaling + insights iOS app built in SwiftUI. Premium AI tier behind a RevenueCat / Stripe paywall.

This repo is a SwiftUI **source tree** (no `.xcodeproj` is committed). Drop the `Lumen/` folder into a new iOS App target in Xcode 15+ (iOS 17+) and you're running.

## Getting started

1. Xcode → **File ▸ New ▸ Project ▸ iOS App** (SwiftUI, Swift, no Core Data, no tests required).
2. Delete the auto-generated `ContentView.swift` and `*App.swift`.
3. Drag the entire `Lumen/` folder from this repo into the project (Copy items if needed, Create groups).
4. Set the deployment target to **iOS 17.0**.
5. Add the **RevenueCat** Swift package (optional — service already has a stub fallback) at `https://github.com/RevenueCat/purchases-ios`.
6. Build & run.

## QA Checklist coverage

This codebase implements the full app-dev QA checklist. **See [CHECKLIST.md](CHECKLIST.md) for an item-by-item map to the code.**

| Category | Where it lives |
|---|---|
| Navigation (tabs, back, deep links, no orphans) | `Navigation/RootTabView.swift`, `Navigation/Router.swift`, `Navigation/DeepLink.swift` |
| Buttons (action, pressed scale, haptics, disabled, loading) | `Components/PrimaryButton.swift`, `Components/HapticManager.swift` |
| States (skeleton, empty, error+retry, offline, success) | `Components/Skeleton.swift`, `Components/EmptyState.swift`, `Components/ErrorState.swift`, `Services/NetworkMonitor.swift` |
| Paywall (plan toggle, purchase, restore, dismiss, error banner auto-dismiss) | `Features/Paywall/PaywallView.swift`, `Features/Paywall/PaywallViewModel.swift` |
| Dark Mode (ThemeManager, no hardcoded black/white, glass, themed tab bar) | `Theme/*` |
| Admin (7-tap easter egg, Keychain-only keys, sandbox toggle) | `Features/Admin/AdminView.swift`, `Services/KeychainStore.swift`, `Services/AdminConfig.swift` |
| Performance (LazyVStack, AsyncImage, debounced search 300ms, task cancel, memory warnings) | `Features/Journal/JournalListView.swift`, `Services/DebouncedText.swift`, `AppState.swift` |

## Architecture

- **MVVM**, one `ObservableObject` view-model per feature.
- `AppState` is the single root environment object.
- All colors flow through `ThemeManager` — there are zero `Color.black` / `Color.white` literals in feature code.
- All async buttons use `PrimaryButton` which owns the loading + disabled + haptic + pressed-scale logic.
- All network-shaped calls go through `JournalService` / `PurchaseService`, which surface `.idle / .loading / .success / .empty / .error` so views can render the right state.

## License

MIT.
