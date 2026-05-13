import SwiftUI
import AppCore
import AppServices
import DesignSystem
import OnboardingFeature
import CaptureFeature
import VaultFeature
import SearchFeature
import PaywallFeature
import SettingsFeature

/// Routes between Onboarding and the main TabView based on auth state.
/// Owns sheet presentation for Capture / Search / Paywall so the feature
/// views don't need to know about each other.
struct RootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.appEnvironment) private var env

    @State private var authState: AuthState = .unknown
    @State private var hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "sv.onboardingCompleted")

    var body: some View {
        Group {
            if !hasCompletedOnboarding || authState.user == nil {
                OnboardingView(
                    model: OnboardingViewModel(auth: env.auth, analytics: env.analytics),
                    onComplete: {
                        hasCompletedOnboarding = true
                        UserDefaults.standard.set(true, forKey: "sv.onboardingCompleted")
                    }
                )
                .transition(.opacity)
            } else if let user = authState.user {
                MainTabs(user: user)
                    .transition(.opacity)
            } else {
                ProgressView().controlSize(.large)
            }
        }
        .animation(.smooth(duration: 0.3), value: authState)
        .animation(.smooth(duration: 0.3), value: hasCompletedOnboarding)
        .task {
            for await state in env.auth.authState {
                self.authState = state
                env.analytics.setUserId(state.user?.id)
            }
        }
    }
}

private struct MainTabs: View {
    let user: User
    @Environment(AppRouter.self) private var router
    @Environment(\.appEnvironment) private var env

    var body: some View {
        @Bindable var router = router

        TabView(selection: $router.tab) {
            VaultView(
                model: VaultViewModel(userId: user.id, items: env.items, analytics: env.analytics),
                onCaptureTapped: { router.presentedSheet = .capture },
                onSearchTapped: { router.presentedSheet = .search }
            )
            .tabItem { Label("Vault", systemImage: "tray.full") }
            .tag(AppRouter.Tab.vault)

            SearchView(
                model: SearchViewModel(userId: user.id, search: env.search, analytics: env.analytics)
            )
            .tabItem { Label("Search", systemImage: "magnifyingglass") }
            .tag(AppRouter.Tab.search)

            SettingsView(
                model: SettingsViewModel(
                    auth: env.auth,
                    subscriptions: env.subscriptions,
                    analytics: env.analytics
                ),
                onUpgrade: { router.presentedSheet = .paywall(.settings) }
            )
            .tabItem { Label("Settings", systemImage: "gearshape") }
            .tag(AppRouter.Tab.settings)
        }
        .tint(Color.svBrand)
        .sheet(item: $router.presentedSheet) { sheet in
            switch sheet {
            case .capture:
                CaptureView(
                    model: CaptureViewModel(
                        userId: user.id,
                        capture: env.capture,
                        analytics: env.analytics
                    )
                )
            case .search:
                SearchView(
                    model: SearchViewModel(
                        userId: user.id,
                        search: env.search,
                        analytics: env.analytics
                    )
                )
            case .paywall(let placement):
                PaywallView(
                    model: PaywallViewModel(
                        placement: placement,
                        subscriptions: env.subscriptions,
                        analytics: env.analytics
                    )
                )
            }
        }
        .task {
            await env.subscriptions.setUser(user.id)
            await env.sync.start(for: user.id)
        }
    }
}

#Preview("Vault state") {
    RootView()
        .environment(AppRouter())
        .environment(\.appEnvironment, .preview(seedItems: VaultItem.previewSet()))
}
