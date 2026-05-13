//  PurchaseService.swift
//  Lumen
//
//  Abstracts RevenueCat behind a protocol so the app:
//   - compiles without RevenueCat installed (uses a mock),
//   - can be swapped to real RevenueCat by adding the SPM package and
//     implementing `RevenueCatPurchaseService`.

import Foundation
import Combine

// MARK: - Models

struct LumenPlan: Identifiable, Equatable, Hashable {
    enum Period: String, Codable { case monthly, yearly, lifetime }
    let id: String
    let title: String
    let period: Period
    let priceLabel: String           // pre-formatted, e.g. "$4.99 / month"
    let badge: String?               // e.g. "Save 40%"
    let trialLabel: String?          // e.g. "7-day free trial"
}

enum PurchaseResult {
    case success
    case userCancelled
    case failed(Error)
}

enum PurchaseError: LocalizedError {
    case notConfigured
    case offline
    case unknown

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Billing isn't configured. Ask the admin to add the RevenueCat key."
        case .offline:       return "You're offline. Try again when you have a connection."
        case .unknown:       return "We couldn't complete the purchase. Please try again."
        }
    }
}

// MARK: - Protocol

protocol PurchaseServicing: AnyObject {
    var isPremiumPublisher: AnyPublisher<Bool, Never> { get }
    var isPremium: Bool { get }

    func plans() async throws -> [LumenPlan]
    func purchase(_ plan: LumenPlan) async -> PurchaseResult
    func restore() async -> PurchaseResult
}

// MARK: - Mock implementation (default)

@MainActor
final class MockPurchaseService: PurchaseServicing, ObservableObject {
    @Published private(set) var isPremiumStored: Bool = false
    var isPremium: Bool { isPremiumStored }
    var isPremiumPublisher: AnyPublisher<Bool, Never> { $isPremiumStored.eraseToAnyPublisher() }

    private let admin: AdminConfig
    private let network: NetworkMonitor

    /// When true, `purchase(_:)` deterministically fails the next time it's called —
    /// used so QA can verify the error banner without flaky randomness.
    var nextPurchaseShouldFail: Bool = false

    init(admin: AdminConfig, network: NetworkMonitor) {
        self.admin = admin
        self.network = network
    }

    func plans() async throws -> [LumenPlan] {
        // Simulate a network round-trip.
        try await Task.sleep(nanoseconds: 600_000_000)
        if !network.isOnline { throw PurchaseError.offline }
        return [
            LumenPlan(id: "monthly",  title: "Monthly",  period: .monthly,
                      priceLabel: "$4.99 / month", badge: nil,         trialLabel: "7-day free trial"),
            LumenPlan(id: "yearly",   title: "Yearly",   period: .yearly,
                      priceLabel: "$29.99 / year", badge: "Save 50%",  trialLabel: "7-day free trial"),
            LumenPlan(id: "lifetime", title: "Lifetime", period: .lifetime,
                      priceLabel: "$79.99 once",    badge: "Best value", trialLabel: nil)
        ]
    }

    func purchase(_ plan: LumenPlan) async -> PurchaseResult {
        if !network.isOnline { return .failed(PurchaseError.offline) }
        try? await Task.sleep(nanoseconds: 1_200_000_000)
        if nextPurchaseShouldFail {
            nextPurchaseShouldFail = false
            return .failed(PurchaseError.unknown)
        }
        isPremiumStored = true
        return .success
    }

    func restore() async -> PurchaseResult {
        if !network.isOnline { return .failed(PurchaseError.offline) }
        try? await Task.sleep(nanoseconds: 800_000_000)
        // Mock: nothing to restore unless we already purchased.
        return isPremiumStored ? .success : .failed(PurchaseError.unknown)
    }

    /// QA helper. Admin-only. Flips entitlement without going through StoreKit.
    func _debugSetPremium(_ value: Bool) {
        isPremiumStored = value
    }
}
