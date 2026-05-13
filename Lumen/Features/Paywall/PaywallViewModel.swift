//  PaywallViewModel.swift
//  Lumen
//
//  Owns the paywall state machine:
//   - load plans (skeleton -> empty/error/loaded)
//   - track selected plan
//   - perform purchase (loading button + success view + error banner)
//   - restore purchases

import SwiftUI
import Combine

enum PaywallStage: Equatable {
    case browsing
    case purchasing
    case restoring
    case success      // post-purchase confirmation
}

@MainActor
final class PaywallViewModel: ObservableObject {
    @Published var plansState: Loadable<[LumenPlan]> = .idle
    @Published var selectedPlanID: String? = nil
    @Published var stage: PaywallStage = .browsing
    @Published var errorMessage: String? = nil      // drives ErrorBanner
    @Published var errorVisible: Bool = false

    private weak var purchase: MockPurchaseService?
    private var task: Task<Void, Never>?

    func bind(_ purchase: MockPurchaseService) {
        self.purchase = purchase
    }

    func load() {
        task?.cancel()
        plansState = .loading
        task = Task { [weak self] in
            guard let self, let purchase = self.purchase else { return }
            do {
                let plans = try await purchase.plans()
                if Task.isCancelled { return }
                if plans.isEmpty {
                    self.plansState = .empty
                } else {
                    self.plansState = .loaded(plans)
                    // Default selection: yearly when present, else first.
                    if self.selectedPlanID == nil {
                        self.selectedPlanID = plans.first(where: { $0.period == .yearly })?.id ?? plans.first?.id
                    }
                }
            } catch {
                if Task.isCancelled { return }
                self.plansState = .failed(error)
            }
        }
    }

    func cancel() { task?.cancel() }

    func selectedPlan() -> LumenPlan? {
        guard let plans = plansState.value, let id = selectedPlanID else { return nil }
        return plans.first(where: { $0.id == id })
    }

    func select(_ plan: LumenPlan) {
        Haptics.play(.selection)
        selectedPlanID = plan.id
    }

    func purchase() async {
        guard let plan = selectedPlan(), let svc = purchase else { return }
        stage = .purchasing
        let result = await svc.purchase(plan)
        switch result {
        case .success:
            stage = .success
            Haptics.play(.success)
        case .userCancelled:
            stage = .browsing
        case .failed(let error):
            stage = .browsing
            present(error: error)
        }
    }

    func restore() async {
        guard let svc = purchase else { return }
        stage = .restoring
        let result = await svc.restore()
        switch result {
        case .success:
            stage = .success
            Haptics.play(.success)
        case .userCancelled:
            stage = .browsing
        case .failed:
            stage = .browsing
            present(error: PurchaseError.unknown)  // Friendly: "no purchases to restore" rolls into generic
            errorMessage = "Nothing to restore."
            errorVisible = true
        }
    }

    private func present(error: Error) {
        let local = (error as? LocalizedError)?.errorDescription
        errorMessage = local ?? error.localizedDescription
        errorVisible = true
    }
}
