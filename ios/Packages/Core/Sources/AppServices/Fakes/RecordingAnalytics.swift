import Foundation
import AppCore

/// Records every event so tests can assert on the funnel.
public final class RecordingAnalyticsService: AnalyticsService, @unchecked Sendable {
    private let events = Locked<[AnalyticsEvent]>([])
    private let userId = Locked<User.ID?>(nil)
    private let userProperties = Locked<[UserPropertyKey: String]>([:])

    public init() {}

    public func track(_ event: AnalyticsEvent) {
        events.write { $0.append(event) }
    }

    public func setUserId(_ id: User.ID?) {
        userId.write { $0 = id }
    }

    public func setUserProperty(_ value: String?, forKey key: UserPropertyKey) {
        userProperties.write { dict in
            if let value { dict[key] = value } else { dict[key] = nil }
        }
    }

    /// Test helpers.
    public var recorded: [AnalyticsEvent] { events.read { $0 } }
    public var currentUserId: User.ID? { userId.read { $0 } }
    public var properties: [UserPropertyKey: String] { userProperties.read { $0 } }

    public func reset() {
        events.write { $0.removeAll() }
        userId.write { $0 = nil }
        userProperties.write { $0.removeAll() }
    }
}

public final class PrintLogService: LogService, @unchecked Sendable {
    private let minLevel: LogLevel
    public init(minLevel: LogLevel = .info) { self.minLevel = minLevel }

    public func log(_ level: LogLevel, _ message: @autoclosure () -> String, metadata: [String: String]) {
        guard level >= minLevel else { return }
        let meta = metadata.isEmpty
            ? ""
            : " " + metadata.map { "\($0.key)=\($0.value)" }.joined(separator: " ")
        print("[\(level.rawValue)] \(message())\(meta)")
    }
}

public final class NoopLogService: LogService, Sendable {
    public init() {}
    public func log(_ level: LogLevel, _ message: @autoclosure () -> String, metadata: [String: String]) {}
}
