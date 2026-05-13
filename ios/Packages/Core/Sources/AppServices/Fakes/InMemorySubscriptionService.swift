import Foundation
import AppCore

public final class InMemorySubscriptionService: SubscriptionService, @unchecked Sendable {
    private let broadcaster = AsyncBroadcaster<SubscriptionStatus>(replayLast: true)
    private let state = Locked<SubscriptionStatus>(.free)

    public init(initial: SubscriptionStatus = .free) {
        state.write { $0 = initial }
        broadcaster.send(initial)
    }

    public var status: AsyncStream<SubscriptionStatus> { broadcaster.subscribe() }

    public var currentStatus: SubscriptionStatus {
        get async { state.read { $0 } }
    }

    public func offerings() async throws -> [SubscriptionOffering] {
        [
            SubscriptionOffering(
                id: "monthly",
                tier: .proMonthly,
                displayName: "Pro Monthly",
                localizedPrice: "$4.99",
                pricePerPeriodNote: "per month",
                trialDays: 7
            ),
            SubscriptionOffering(
                id: "annual",
                tier: .proAnnual,
                displayName: "Pro Annual",
                localizedPrice: "$39.99",
                pricePerPeriodNote: "per year",
                trialDays: 7
            ),
            SubscriptionOffering(
                id: "lifetime",
                tier: .proLifetime,
                displayName: "Pro Lifetime",
                localizedPrice: "$99.99",
                pricePerPeriodNote: nil,
                trialDays: nil
            ),
        ]
    }

    public func purchase(_ offering: SubscriptionOffering) async throws -> SubscriptionStatus {
        let next: SubscriptionStatus
        switch offering.tier {
        case .free:
            next = .free
        case .proLifetime:
            next = SubscriptionStatus(tier: .proLifetime)
        case .proMonthly:
            next = SubscriptionStatus(
                tier: .proMonthly,
                expiresAt: Date().addingTimeInterval(60 * 60 * 24 * 30),
                isInTrial: offering.trialDays != nil,
                willRenew: true
            )
        case .proAnnual:
            next = SubscriptionStatus(
                tier: .proAnnual,
                expiresAt: Date().addingTimeInterval(60 * 60 * 24 * 365),
                isInTrial: offering.trialDays != nil,
                willRenew: true
            )
        }
        update(next)
        return next
    }

    public func restore() async throws -> SubscriptionStatus {
        state.read { $0 }
    }

    public func setUser(_ userId: User.ID?) async {
        // No-op for the in-memory implementation.
    }

    /// Test helper for previews / unit tests.
    public func _setStatus(_ status: SubscriptionStatus) {
        update(status)
    }

    private func update(_ next: SubscriptionStatus) {
        state.write { $0 = next }
        broadcaster.send(next)
    }
}
