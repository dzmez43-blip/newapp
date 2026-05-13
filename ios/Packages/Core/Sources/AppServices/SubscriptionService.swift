import Foundation
import AppCore

/// RevenueCat-fronted subscription port. Features use this to read
/// entitlement state and trigger purchases. Webhooks update the user's
/// Firestore document; this service streams the resolved status.
public protocol SubscriptionService: Sendable {
    /// Latest subscription status, recomputed when entitlements change.
    var status: AsyncStream<SubscriptionStatus> { get }

    /// Snapshot for non-stream callers.
    var currentStatus: SubscriptionStatus { get async }

    /// Available offerings (price strings already localized). `nil` if the
    /// SDK hasn't fetched them yet.
    func offerings() async throws -> [SubscriptionOffering]

    /// Initiate purchase. Returns the new status on success. The implementation
    /// is responsible for surfacing user cancellation as `DomainError.cancelled`.
    func purchase(_ offering: SubscriptionOffering) async throws -> SubscriptionStatus

    /// Restore previous purchases (for users reinstalling).
    func restore() async throws -> SubscriptionStatus

    /// Tell the SDK who the current user is. Call after auth changes.
    func setUser(_ userId: User.ID?) async
}

public struct SubscriptionOffering: Hashable, Sendable, Identifiable {
    public typealias ID = Identifier<SubscriptionOffering>

    public var id: ID
    public var tier: SubscriptionTier
    public var displayName: String
    public var localizedPrice: String         // already formatted, e.g. "$4.99"
    public var pricePerPeriodNote: String?    // e.g. "per month"
    public var trialDays: Int?

    public init(
        id: ID,
        tier: SubscriptionTier,
        displayName: String,
        localizedPrice: String,
        pricePerPeriodNote: String? = nil,
        trialDays: Int? = nil
    ) {
        self.id = id
        self.tier = tier
        self.displayName = displayName
        self.localizedPrice = localizedPrice
        self.pricePerPeriodNote = pricePerPeriodNote
        self.trialDays = trialDays
    }
}
