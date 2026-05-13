import Foundation
import AppCore
import AppServices
import FirebaseAnalytics

public final class LiveAnalyticsService: AnalyticsService, @unchecked Sendable {
    public init() {}

    public func track(_ event: AnalyticsEvent) {
        // Firebase requires `[String: Any]?` for parameters. We map our
        // tightly-typed `parameters` (which is `[String: any Sendable]`) into
        // it. Disallowed types are dropped silently — should never happen
        // because AnalyticsEvent only emits string/int/double values.
        var safeParams: [String: Any]? = nil
        if !event.parameters.isEmpty {
            safeParams = event.parameters.compactMapValues { value -> Any? in
                switch value {
                case let s as String: return s
                case let i as Int:    return i
                case let d as Double: return d
                case let b as Bool:   return b
                default:              return nil
                }
            }
        }
        Analytics.logEvent(event.name, parameters: safeParams)
    }

    public func setUserId(_ userId: User.ID?) {
        Analytics.setUserID(userId?.raw)
    }

    public func setUserProperty(_ value: String?, forKey key: UserPropertyKey) {
        Analytics.setUserProperty(value, forName: key.rawValue)
    }
}
