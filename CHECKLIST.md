# QA Checklist — implementation map

This document maps each item in the launch checklist to the code that satisfies it. Reviewers can scan this once and then dive into the specific file.

## Navigation

| Item | Where |
|---|---|
| Every tab navigates correctly | `Lumen/Navigation/RootTabView.swift` — `TabView` with one `NavigationStack(path:)` per tab. |
| Every back button works | Native `NavigationStack`; per-tab paths bound on `Router`. |
| Every NavigationLink has a destination | `Lumen/Navigation/RouteDestinations.swift` — single switch over `Route` covers every push site. |
| No orphan screens | All screens are reachable from a tab root or a deep link; every `Route` case is handled. |
| Deep links handled | `Lumen/Navigation/DeepLink.swift` — `lumen://journal`, `/journal/<uuid>`, `/compose`, `/insights`, `/insights/<metric>`, `/paywall`, `/admin`. |

## Buttons

| Item | Where |
|---|---|
| Every button has an action | All filled CTAs use `PrimaryButton`. Plain `Button`s use `.buttonStyle(.pressable)` and always have an `action`. |
| Every button has a pressed state (0.96–0.97) | `PrimaryButton.swift` (`scaleEffect(... ? 0.96 : 1.0)`) and `PressableStyle.swift` (configurable, default 0.96). |
| Every button has haptic feedback | `Components/HapticManager.swift` (`Haptics.play(...)`) called from `PrimaryButton.action()` and `PressableStyle.onChange(isPressed:)`. |
| Disabled states correctly shown | `PrimaryButton` dims to 0.5 opacity when `isEnabled == false`; `.disabled()` applied. |
| Loading states on async buttons | `PrimaryButton.isLoading` swaps a `ProgressView` for the label and forces non-tappable. |

## States

| Item | Where |
|---|---|
| Loading skeleton on every list | `Components/Skeleton.swift` (`SkeletonRow`, `SkeletonList`); `Components/AsyncContent.swift` renders it in `.loading`. |
| Empty states on every list | `Components/EmptyState.swift`; rendered in `.empty` by `AsyncContent`. |
| Error states with retry on every network call | `Components/ErrorState.swift`; rendered in `.failed` with mandatory `retry` closure. |
| Offline mode graceful fallback | `Services/NetworkMonitor.swift` + `Components/OfflineBanner.swift`; `JournalService` is local-first. |
| Success confirmations shown | `Components/ErrorState.swift` (`SuccessToast`) + `AppState.showSuccess(_:)` — used after journal save and purchase. |

## Paywall

| Item | Where |
|---|---|
| Plan selection toggles correctly | `Features/Paywall/PaywallView.swift` (radio cards + ring); `PaywallViewModel.select(_:)`. |
| CTA button triggers purchase flow | `cta` section in `PaywallView`; `PaywallViewModel.purchase()`. |
| Loading state during purchase | `PrimaryButton(isLoading: vm.stage == .purchasing, ...)`. |
| Success view after purchase | Full-screen `successView` in `PaywallView` when `stage == .success`. |
| Error banner on failure with auto-dismiss | `vm.errorVisible` + `Components/ErrorState.ErrorBanner` (autoDismiss 4s default). |
| Restore purchases works | `PaywallViewModel.restore()`; ghost `PrimaryButton` with its own loading state. |
| Dismiss button always visible | Floating "X" overlay in `PaywallView`. `interactiveDismissDisabled` only while transactions are in flight. |

## Dark Mode

| Item | Where |
|---|---|
| All colors use ThemeManager | `Lumen/Theme/ThemeManager.swift` exposes every semantic color used in the app. |
| No hardcoded Color.black or Color.white | Verified by inspection; only mention in `ThemeManager.swift` is the rule comment. |
| Glassmorphism visible in both modes | `Lumen/Theme/Glass.swift` — uses `.ultraThinMaterial` + theme tint so it's visible in light and dark. |
| Tab bar adapts to theme | `RootTabView.applyTabBarAppearance(theme:)` reads tokens and reapplies on appearance change. |

## Admin

| Item | Where |
|---|---|
| Hidden behind Easter egg (7 taps on version) | `Features/Profile/ProfileView.handleVersionTap()` — 7 taps within 1.5s sets `admin.isAdminUnlocked = true`. |
| Stripe keys stored in Keychain only | `Services/KeychainStore.swift` (`stripePublishableKey`, `stripeSecretKey`); `AdminView` reads/writes via `AdminConfig.setKey(_:for:)`. |
| RevenueCat key stored in Keychain only | Same path with key `revenueCatKey`. |
| Sandbox/production toggle works | `AdminConfig.environment` (segmented control in `AdminView.environmentCard`), persisted in `UserDefaults`. |

## Performance

| Item | Where |
|---|---|
| LazyVStack used for all long lists | Today, Journal list, Insights, Profile, Admin, Paywall — all use `LazyVStack`. |
| AsyncImage used for all remote images | `Features/Journal/JournalRow.swift` and `Features/Journal/JournalEntryView.swift` — `AsyncImage` with `Skeleton` placeholder + failure fallback. |
| Debounced search input (300ms) | `Services/DebouncedText.swift` (Combine `.debounce(for: .seconds(0.3))`); used by `JournalListView`. |
| Background task cancellation on view disappear | Every view-model exposes `cancel()`, called from `.onDisappear`. |
| Memory warnings handled | `App/AppState.registerForMemoryWarnings()` subscribes to `UIApplication.didReceiveMemoryWarningNotification` and clears `URLCache.shared`. |
