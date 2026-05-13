import Foundation
import Observation
import AppCore

/// Single source of truth for top-level navigation. Stored in the
/// environment so any feature can request a tab change or sheet.
@MainActor
@Observable
public final class AppRouter {
    public enum Tab: Hashable, Sendable {
        case vault
        case search
        case settings
    }

    public enum Sheet: Identifiable, Hashable, Sendable {
        case capture
        case search
        case paywall(AnalyticsEvent.PaywallPlacement)

        public var id: String {
            switch self {
            case .capture:                  "capture"
            case .search:                   "search"
            case .paywall(let placement):   "paywall.\(placement.rawValue)"
            }
        }
    }

    public var tab: Tab = .vault
    public var presentedSheet: Sheet?

    public init() {}

    public func showPaywall(_ placement: AnalyticsEvent.PaywallPlacement) {
        presentedSheet = .paywall(placement)
    }
}
