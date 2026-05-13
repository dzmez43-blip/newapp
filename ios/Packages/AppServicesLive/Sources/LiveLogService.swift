import Foundation
import AppCore
import AppServices

#if canImport(OSLog)
import OSLog
#endif
#if canImport(FirebaseCrashlytics)
import FirebaseCrashlytics
#endif

/// Production logger. Uses `os.Logger` for system console + Crashlytics
/// breadcrumbs for non-PII metadata. Severity above `.warning` writes a
/// non-fatal record to Crashlytics so we can correlate with crashes.
public final class LiveLogService: LogService, @unchecked Sendable {
    private let subsystem: String
    private let category: String

    #if canImport(OSLog)
    private let logger: Logger
    #endif

    public init(subsystem: String = AppInfo.bundleIdentifier, category: String = "app") {
        self.subsystem = subsystem
        self.category = category
        #if canImport(OSLog)
        self.logger = Logger(subsystem: subsystem, category: category)
        #endif
    }

    public func log(_ level: LogLevel, _ message: @autoclosure () -> String, metadata: [String: String]) {
        let text = message()

        #if canImport(OSLog)
        switch level {
        case .debug:    logger.debug("\(text, privacy: .private)")
        case .info:     logger.info("\(text, privacy: .private)")
        case .notice:   logger.notice("\(text, privacy: .private)")
        case .warning:  logger.warning("\(text, privacy: .private)")
        case .error:    logger.error("\(text, privacy: .private)")
        case .critical: logger.critical("\(text, privacy: .private)")
        }
        #endif

        #if canImport(FirebaseCrashlytics)
        // Send only non-PII metadata to Crashlytics. The text body itself is
        // not forwarded; it may contain user content.
        if !metadata.isEmpty {
            for (key, value) in metadata {
                Crashlytics.crashlytics().setCustomValue(value, forKey: key)
            }
        }
        if level >= .error {
            let err = NSError(
                domain: "ScrollVault.\(category)",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "log.\(level.rawValue)"]
            )
            Crashlytics.crashlytics().record(error: err)
        }
        #endif
    }
}
