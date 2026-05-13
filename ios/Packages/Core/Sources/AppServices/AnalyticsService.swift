import Foundation
import AppCore

/// Send analytics events. Implementations forward to Firebase Analytics or
/// no-op (in tests / for users who opted out).
public protocol AnalyticsService: Sendable {
    func track(_ event: AnalyticsEvent)

    /// Set user properties. Keep these few — they're searchable in dashboards
    /// and we pay per cardinality.
    func setUserId(_ userId: User.ID?)
    func setUserProperty(_ value: String?, forKey key: UserPropertyKey)
}

public enum UserPropertyKey: String, Hashable, Sendable, CaseIterable {
    case subscriptionTier
    case onboardingCompleted
    case appVersion
    case locale
}

/// Logging port. Distinct from analytics: logs are for debugging and CI,
/// not for funnels. Backend writes go to Cloud Logging via Functions.
public protocol LogService: Sendable {
    func log(_ level: LogLevel, _ message: @autoclosure () -> String, metadata: [String: String])
}

public enum LogLevel: String, Hashable, Sendable, Comparable {
    case debug, info, notice, warning, error, critical
    public static func < (a: Self, b: Self) -> Bool { a.rank < b.rank }
    private var rank: Int {
        switch self {
        case .debug: 0; case .info: 1; case .notice: 2;
        case .warning: 3; case .error: 4; case .critical: 5
        }
    }
}

public extension LogService {
    func debug(_ message: @autoclosure () -> String, metadata: [String: String] = [:]) {
        log(.debug, message(), metadata: metadata)
    }
    func info(_ message: @autoclosure () -> String, metadata: [String: String] = [:]) {
        log(.info, message(), metadata: metadata)
    }
    func warn(_ message: @autoclosure () -> String, metadata: [String: String] = [:]) {
        log(.warning, message(), metadata: metadata)
    }
    func error(_ message: @autoclosure () -> String, metadata: [String: String] = [:]) {
        log(.error, message(), metadata: metadata)
    }
}
