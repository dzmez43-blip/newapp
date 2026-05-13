import Foundation
import AppCore
import AppServices
import FirebaseCore
import FirebaseAppCheck
import RevenueCat

#if canImport(UIKit)
import UIKit
#endif

/// Single composition root used by the App target. Configures Firebase,
/// App Check, and RevenueCat at launch and produces a fully-wired
/// `AppEnvironment`.
public enum LiveServices {
    /// Call from `application(_:didFinishLaunchingWithOptions:)`.
    public static func configure(revenueCatPublicKey: String) {
        // Configure App Check before Firebase so callable functions are
        // protected from launch.
        let providerFactory = DeviceCheckProviderFactory()
        AppCheck.setAppCheckProviderFactory(providerFactory)

        FirebaseApp.configure()

        Purchases.logLevel = .warn
        Purchases.configure(withAPIKey: revenueCatPublicKey)
    }

    /// Build the production environment. Must be called *after* `configure`.
    public static func makeEnvironment() -> AppEnvironment {
        let log = LiveLogService(category: "live")
        let analytics = LiveAnalyticsService()
        let auth = LiveAuthService()
        let extraction = LiveExtractionService()
        let storage = LiveStorageService()
        let onDevice = LiveOnDeviceEmbeddingService()
        let cloud = LiveCloudEmbeddingService()
        let subscriptions = LiveSubscriptionService()

        // The following two are placeholders — Persistence and SearchKit
        // packages provide the real implementations. We pull them in via
        // the App target rather than from this module.
        let items = InMemoryItemRepository()
        let search = InMemorySearchService(embedder: onDevice)
        let capture = InMemoryCaptureService(items: items, extraction: extraction, search: search, storage: storage)
        let sync = InMemorySyncService()

        return AppEnvironment(
            auth: auth,
            items: items,
            capture: capture,
            search: search,
            extraction: extraction,
            onDeviceEmbedding: onDevice,
            cloudEmbedding: cloud,
            storage: storage,
            sync: sync,
            subscriptions: subscriptions,
            analytics: analytics,
            log: log,
            clock: SystemClock()
        )
    }
}
