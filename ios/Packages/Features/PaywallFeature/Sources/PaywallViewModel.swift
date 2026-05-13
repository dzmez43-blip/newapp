#if canImport(SwiftUI)
import Foundation
import Observation
import AppCore
import AppServices

@MainActor
@Observable
public final class PaywallViewModel {
    public private(set) var offerings: [SubscriptionOffering] = []
    public private(set) var isLoading = false
    public private(set) var isPurchasing = false
    public var selectedOffering: SubscriptionOffering?
    public var lastError: DomainError?

    private let placement: AnalyticsEvent.PaywallPlacement
    private let subscriptions: any SubscriptionService
    private let analytics: any AnalyticsService

    public init(
        placement: AnalyticsEvent.PaywallPlacement,
        subscriptions: any SubscriptionService,
        analytics: any AnalyticsService
    ) {
        self.placement = placement
        self.subscriptions = subscriptions
        self.analytics = analytics
    }

    public func load() async {
        analytics.track(.paywallShown(placement: placement))
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await subscriptions.offerings()
            offerings = result
            // Default to the annual plan if available, otherwise the first.
            selectedOffering = result.first(where: { $0.tier == .proAnnual }) ?? result.first
        } catch let domain as DomainError {
            lastError = domain
        } catch {
            lastError = .unknown(error.localizedDescription)
        }
    }

    public func purchaseSelected() async -> Bool {
        guard let offering = selectedOffering else { return false }
        isPurchasing = true
        defer { isPurchasing = false }
        analytics.track(.purchaseStarted(productId: offering.id.raw))
        do {
            let status = try await subscriptions.purchase(offering)
            analytics.track(.purchaseCompleted(productId: offering.id.raw))
            return status.isActive
        } catch DomainError.cancelled {
            analytics.track(.purchaseCancelled(productId: offering.id.raw))
            return false
        } catch let domain as DomainError {
            lastError = domain
            analytics.track(.purchaseFailed(productId: offering.id.raw, reason: String(describing: domain)))
            return false
        } catch {
            lastError = .unknown(error.localizedDescription)
            return false
        }
    }

    public func restore() async {
        analytics.track(.restorePurchases)
        do {
            _ = try await subscriptions.restore()
        } catch let domain as DomainError {
            lastError = domain
        } catch {
            lastError = .unknown(error.localizedDescription)
        }
    }
}
#endif
