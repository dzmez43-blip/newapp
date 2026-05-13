//  AppState.swift
//  Lumen
//
//  Single root environment object. Owns services and reacts to lifecycle
//  events (memory warnings, scene phase) for performance.

import SwiftUI
import Combine

@MainActor
final class AppState: ObservableObject {
    // Services
    let theme: ThemeManager
    let network: NetworkMonitor
    let admin: AdminConfig
    let journal: JournalService
    let purchase: MockPurchaseService

    // Cross-cutting UI flags
    @Published var memoryWarningCount: Int = 0
    @Published var paywallShouldPresent: Bool = false   // listened to by RootTabView
    @Published var bannerError: String? = nil           // global ErrorBanner
    @Published var successToast: String? = nil          // global SuccessToast

    private var bag = Set<AnyCancellable>()

    init() {
        let theme    = ThemeManager()
        let network  = NetworkMonitor()
        let admin    = AdminConfig()
        let journal  = JournalService()
        let purchase = MockPurchaseService(admin: admin, network: network)

        self.theme    = theme
        self.network  = network
        self.admin    = admin
        self.journal  = journal
        self.purchase = purchase

        registerForMemoryWarnings()
    }

    // MARK: - Memory warnings (perf checklist)

    private func registerForMemoryWarnings() {
        #if canImport(UIKit)
        NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.memoryWarningCount += 1
                self.handleMemoryPressure()
            }
            .store(in: &bag)
        #endif
    }

    /// Drop in-memory caches that can be regenerated. Currently the journal
    /// list is the only on-heap cache; `JournalService` reloads from disk on
    /// the next fetch.
    private func handleMemoryPressure() {
        URLCache.shared.removeAllCachedResponses()
    }

    // MARK: - Global UI helpers

    func showError(_ message: String) {
        bannerError = message
    }

    func showSuccess(_ message: String) {
        successToast = message
    }
}
