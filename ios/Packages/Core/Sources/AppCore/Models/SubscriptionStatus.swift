import Foundation

/// User-facing subscription tier.
public enum SubscriptionTier: String, Hashable, Sendable, Codable {
    case free
    case proMonthly
    case proAnnual
    case proLifetime
}

/// Resolved entitlement state. Source of truth: RevenueCat (via webhook
/// mirrored to Firestore). The iOS app reads this and gates features.
public struct SubscriptionStatus: Hashable, Sendable, Codable {
    public var tier: SubscriptionTier
    public var expiresAt: Date?
    public var isInTrial: Bool
    public var willRenew: Bool

    public init(
        tier: SubscriptionTier = .free,
        expiresAt: Date? = nil,
        isInTrial: Bool = false,
        willRenew: Bool = false
    ) {
        self.tier = tier
        self.expiresAt = expiresAt
        self.isInTrial = isInTrial
        self.willRenew = willRenew
    }

    public static let free = SubscriptionStatus(tier: .free)

    public var isActive: Bool {
        switch tier {
        case .free: return false
        case .proLifetime: return true
        case .proMonthly, .proAnnual:
            guard let expiresAt else { return false }
            return expiresAt > Date()
        }
    }

    /// Returns true if the user is past expiry but inside the platform's
    /// grace period (7 days). UI can show "renewal failed, fix payment".
    public func isInGracePeriod(now: Date = Date()) -> Bool {
        guard let expiresAt, !isActive else { return false }
        let graceWindow: TimeInterval = 60 * 60 * 24 * 7
        return now.timeIntervalSince(expiresAt) < graceWindow
    }
}

/// Hard limits for a tier. Kept as a value so tests can override.
public struct TierLimits: Hashable, Sendable {
    public let maxItems: Int
    public let cloudSync: Bool
    public let cloudEmbeddings: Bool
    public let voiceCapture: Bool

    public init(
        maxItems: Int,
        cloudSync: Bool,
        cloudEmbeddings: Bool,
        voiceCapture: Bool
    ) {
        self.maxItems = maxItems
        self.cloudSync = cloudSync
        self.cloudEmbeddings = cloudEmbeddings
        self.voiceCapture = voiceCapture
    }

    public static let free = TierLimits(
        maxItems: 50,
        cloudSync: false,
        cloudEmbeddings: false,
        voiceCapture: false
    )

    public static let pro = TierLimits(
        maxItems: .max,
        cloudSync: true,
        cloudEmbeddings: true,
        voiceCapture: true
    )

    public static func limits(for tier: SubscriptionTier) -> TierLimits {
        switch tier {
        case .free: return .free
        case .proMonthly, .proAnnual, .proLifetime: return .pro
        }
    }
}
