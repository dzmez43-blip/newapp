import Foundation
import AppCore

/// The full set of services a feature can ask for. Constructed exactly once
/// in the App target; passed down via `@Environment(\.appEnvironment)` or
/// constructor injection. Tests construct a custom env from `.preview` or
/// `.test` factories on the live-services side.
///
/// We choose `any Service` over generics here for simplicity. Performance
/// is fine because dispatch happens at user-interaction speeds, not in tight
/// loops.
public struct AppEnvironment: Sendable {
    public var auth: any AuthService
    public var items: any ItemRepository
    public var capture: any CaptureService
    public var search: any SearchService
    public var extraction: any ExtractionService
    public var onDeviceEmbedding: any EmbeddingService
    public var cloudEmbedding: any EmbeddingService
    public var storage: any StorageService
    public var sync: any SyncService
    public var subscriptions: any SubscriptionService
    public var analytics: any AnalyticsService
    public var log: any LogService
    public var clock: any Clock

    public init(
        auth: any AuthService,
        items: any ItemRepository,
        capture: any CaptureService,
        search: any SearchService,
        extraction: any ExtractionService,
        onDeviceEmbedding: any EmbeddingService,
        cloudEmbedding: any EmbeddingService,
        storage: any StorageService,
        sync: any SyncService,
        subscriptions: any SubscriptionService,
        analytics: any AnalyticsService,
        log: any LogService,
        clock: any Clock
    ) {
        self.auth = auth
        self.items = items
        self.capture = capture
        self.search = search
        self.extraction = extraction
        self.onDeviceEmbedding = onDeviceEmbedding
        self.cloudEmbedding = cloudEmbedding
        self.storage = storage
        self.sync = sync
        self.subscriptions = subscriptions
        self.analytics = analytics
        self.log = log
        self.clock = clock
    }
}

/// Tiny clock abstraction so tests can run with virtual time. We do not
/// pull in swift-clocks for this; the app's needs are minimal.
public protocol Clock: Sendable {
    func now() -> Date
}

public struct SystemClock: Clock {
    public init() {}
    public func now() -> Date { Date() }
}
