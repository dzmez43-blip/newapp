//  RootTabView.swift
//  Lumen
//
//  Themed tab bar that:
//   - drives Router.selectedTab
//   - holds one NavigationStack per tab (real back-button navigation)
//   - presents the paywall sheet
//   - shows global error banner + success toast
//   - shows the offline banner

import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var app: AppState

    var body: some View {
        ZStack(alignment: .top) {
            theme.bg.ignoresSafeArea()

            TabView(selection: tabBinding) {
                tab(.today)    { TodayView() }
                tab(.journal)  { JournalListView() }
                tab(.insights) { InsightsView() }
                tab(.profile)  { ProfileView() }
            }
            .tint(theme.accent)
            // Themed tab bar — adapts to color scheme via ThemeManager.
            .onAppear { Self.applyTabBarAppearance(theme: theme) }
            .onChange(of: theme.appearance) { _, _ in
                Self.applyTabBarAppearance(theme: theme)
            }

            VStack(spacing: 8) {
                OfflineBanner()
                if let msg = app.bannerError {
                    ErrorBanner(message: msg, isVisible: errorBinding)
                }
            }
            .padding(.top, 4)
            .animation(.spring(response: 0.3, dampingFraction: 0.85), value: app.bannerError)

            VStack {
                Spacer()
                if let msg = app.successToast {
                    SuccessToast(message: msg, isVisible: successBinding)
                        .padding(.bottom, 100)
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.85), value: app.successToast)
        }
        .sheet(isPresented: $router.presentPaywall) {
            PaywallView()
        }
    }

    // MARK: - Per-tab NavigationStack

    @ViewBuilder
    private func tab<Content: View>(
        _ tab: AppTab,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        NavigationStack(path: pathBinding(for: tab)) {
            content()
                .routeDestinations()
        }
        .tabItem {
            Label(tab.title, systemImage: tab.systemImage)
        }
        .tag(tab)
    }

    // MARK: - Bindings

    private var tabBinding: Binding<AppTab> {
        Binding(
            get: { router.selectedTab },
            set: { newTab in
                Haptics.play(.selection)
                // Tap-on-active-tab pops to root (iOS standard behavior).
                if newTab == router.selectedTab {
                    router.popToRoot(newTab)
                } else {
                    router.selectedTab = newTab
                }
            }
        )
    }

    private func pathBinding(for tab: AppTab) -> Binding<[Route]> {
        switch tab {
        case .today:    return Binding(get: { router.todayPath },    set: { router.todayPath = $0 })
        case .journal:  return Binding(get: { router.journalPath },  set: { router.journalPath = $0 })
        case .insights: return Binding(get: { router.insightsPath }, set: { router.insightsPath = $0 })
        case .profile:  return Binding(get: { router.profilePath },  set: { router.profilePath = $0 })
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { app.bannerError != nil },
            set: { newValue in if !newValue { app.bannerError = nil } }
        )
    }

    private var successBinding: Binding<Bool> {
        Binding(
            get: { app.successToast != nil },
            set: { newValue in if !newValue { app.successToast = nil } }
        )
    }

    // MARK: - Themed tab bar

    /// Applies a theme-aware tab bar appearance. Reads ThemeManager colors so
    /// the tab bar respects light/dark + the user's chosen appearance.
    static func applyTabBarAppearance(theme: ThemeManager) {
        #if canImport(UIKit)
        let appearance = UITabBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundColor = UIColor(theme.tabBarBG)
        appearance.shadowColor     = UIColor(theme.tabBarStroke)

        let normal   = UIColor(theme.textTertiary)
        let selected = UIColor(theme.accent)

        appearance.stackedLayoutAppearance.normal.iconColor   = normal
        appearance.stackedLayoutAppearance.selected.iconColor = selected
        appearance.stackedLayoutAppearance.normal.titleTextAttributes   = [.foregroundColor: normal]
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: selected]

        UITabBar.appearance().standardAppearance   = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
        #endif
    }
}
