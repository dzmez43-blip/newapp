import Foundation

/// Quota gate. Pure logic; called by capture flows before persisting an
/// item to give the UI an early "upgrade" prompt.
public enum Quota {
    public static func canAddItem(currentCount: Int, tier: SubscriptionTier) -> Bool {
        let limits = TierLimits.limits(for: tier)
        return currentCount < limits.maxItems
    }

    /// Returns how many slots remain before the user hits the cap, or `nil`
    /// for unlimited tiers.
    public static func remainingItems(currentCount: Int, tier: SubscriptionTier) -> Int? {
        let limits = TierLimits.limits(for: tier)
        if limits.maxItems == .max { return nil }
        return max(0, limits.maxItems - currentCount)
    }

    /// Returns true when a free user is one item away from the cap. UI
    /// uses this to show a soft paywall.
    public static func isApproachingLimit(currentCount: Int, tier: SubscriptionTier) -> Bool {
        guard let remaining = remainingItems(currentCount: currentCount, tier: tier) else { return false }
        return remaining > 0 && remaining <= 5
    }
}
