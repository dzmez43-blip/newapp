import Foundation

/// The exhaustive list of events the app tracks. Adding a new event here
/// is the only way to log; this prevents string-typo'd events drifting
/// across the codebase. Property keys and value types are owned by this
/// enum, so analytics dashboards stay stable.
public enum AnalyticsEvent: Hashable, Sendable {
    // Lifecycle
    case appOpened
    case sessionStarted
    case onboardingStarted
    case onboardingCompleted(stepsSeen: Int)

    // Capture
    case itemCaptured(kind: ItemKind, source: ItemSource)
    case itemCaptureFailed(reason: String)

    // Search
    case searchPerformed(queryLength: Int, resultCount: Int, latencyMs: Int)
    case searchResultOpened(rank: Int)

    // Subscriptions
    case paywallShown(placement: PaywallPlacement)
    case purchaseStarted(productId: String)
    case purchaseCompleted(productId: String)
    case purchaseCancelled(productId: String)
    case purchaseFailed(productId: String, reason: String)
    case restorePurchases

    // Account
    case signedIn(method: SignInMethod)
    case signedOut
    case accountDeleted

    public enum PaywallPlacement: String, Hashable, Sendable {
        case onboarding
        case capture
        case search
        case settings
        case quotaHit
    }

    public enum SignInMethod: String, Hashable, Sendable {
        case apple
        case anonymous
        case emailLink
    }

    /// Stable string name as it lands in Firebase Analytics. Keep <= 40 chars
    /// (Firebase limit) and snake_case.
    public var name: String {
        switch self {
        case .appOpened:                 return "app_opened"
        case .sessionStarted:            return "session_started"
        case .onboardingStarted:         return "onboarding_started"
        case .onboardingCompleted:       return "onboarding_completed"
        case .itemCaptured:              return "item_captured"
        case .itemCaptureFailed:         return "item_capture_failed"
        case .searchPerformed:           return "search_performed"
        case .searchResultOpened:        return "search_result_opened"
        case .paywallShown:              return "paywall_shown"
        case .purchaseStarted:           return "purchase_started"
        case .purchaseCompleted:         return "purchase_completed"
        case .purchaseCancelled:         return "purchase_cancelled"
        case .purchaseFailed:            return "purchase_failed"
        case .restorePurchases:          return "restore_purchases"
        case .signedIn:                  return "signed_in"
        case .signedOut:                 return "signed_out"
        case .accountDeleted:            return "account_deleted"
        }
    }

    /// Parameters for the analytics SDK. Values are kept simple
    /// (string / int / double) to satisfy Firebase Analytics constraints.
    public var parameters: [String: any Sendable] {
        switch self {
        case .appOpened, .sessionStarted, .onboardingStarted,
             .signedOut, .accountDeleted, .restorePurchases:
            return [:]
        case .onboardingCompleted(let steps):
            return ["steps_seen": steps]
        case .itemCaptured(let kind, let source):
            return ["kind": kind.rawValue, "source": source.rawValue]
        case .itemCaptureFailed(let reason):
            return ["reason": reason]
        case .searchPerformed(let len, let count, let latency):
            return ["query_length": len, "result_count": count, "latency_ms": latency]
        case .searchResultOpened(let rank):
            return ["rank": rank]
        case .paywallShown(let placement):
            return ["placement": placement.rawValue]
        case .purchaseStarted(let id),
             .purchaseCompleted(let id),
             .purchaseCancelled(let id):
            return ["product_id": id]
        case .purchaseFailed(let id, let reason):
            return ["product_id": id, "reason": reason]
        case .signedIn(let method):
            return ["method": method.rawValue]
        }
    }
}
