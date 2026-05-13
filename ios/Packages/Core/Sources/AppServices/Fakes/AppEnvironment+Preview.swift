import Foundation
import AppCore

public extension AppEnvironment {
    /// A fully-wired in-memory environment for SwiftUI Previews and unit
    /// tests. Optionally seeded with items so the vault and search screens
    /// have something to render.
    static func preview(seedItems: [VaultItem] = []) -> AppEnvironment {
        let auth          = InMemoryAuthService(initial: .signedIn(.previewUser))
        let items         = InMemoryItemRepository(seed: seedItems)
        let extraction    = InMemoryExtractionService()
        let storage       = InMemoryStorageService()
        let onDevice      = HashEmbeddingService(provider: .onDeviceNL, dimension: 64)
        let cloud         = HashEmbeddingService(provider: .openAITextSmall, dimension: 64)
        let search        = InMemorySearchService(embedder: onDevice)
        let capture       = InMemoryCaptureService(
            items: items, extraction: extraction, search: search, storage: storage
        )
        let sync          = InMemorySyncService()
        let subscriptions = InMemorySubscriptionService(initial: .free)
        let analytics     = RecordingAnalyticsService()

        // Pre-index the seed so the preview vault is searchable.
        for item in seedItems {
            Task { try? await search.index(item) }
        }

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
            log: PrintLogService(minLevel: .warning),
            clock: SystemClock()
        )
    }
}

public extension User {
    static let previewUser = User(
        id: "preview-user",
        displayName: "Preview User",
        email: "preview@scrollvault.app",
        isAnonymous: false,
        createdAt: Date(),
        subscription: .free
    )

    static let previewProUser = User(
        id: "preview-pro",
        displayName: "Pro User",
        email: "pro@scrollvault.app",
        isAnonymous: false,
        createdAt: Date(),
        subscription: SubscriptionStatus(tier: .proLifetime)
    )
}

public extension VaultItem {
    /// Mocked items for previews. Span kinds and sources so list cells look
    /// representative.
    static func previewSet(ownedBy userId: User.ID = "preview-user") -> [VaultItem] {
        [
            VaultItem(
                ownerId: userId,
                kind: .link,
                source: .tiktok,
                title: "Miso glazed salmon recipe",
                note: "tried this last night, 10/10",
                sourceURL: URL(string: "https://www.tiktok.com/@chef/video/123"),
                extractedText: "Step 1: whisk miso, mirin, sake, sugar. Step 2: glaze salmon. Step 3: broil 8 min.",
                processing: .ready
            ),
            VaultItem(
                ownerId: userId,
                kind: .image,
                source: .shareSheet,
                title: "Apartment wishlist",
                extractedText: "Brooklyn 1BR with exposed brick and a roof deck",
                processing: .ready
            ),
            VaultItem(
                ownerId: userId,
                kind: .text,
                source: .manual,
                title: "Reading list",
                note: "Designing Data-Intensive Applications, Working in Public, The Manager's Path",
                processing: .ready
            ),
            VaultItem(
                ownerId: userId,
                kind: .video,
                source: .youtube,
                title: "How LLMs work, in 10 minutes",
                sourceURL: URL(string: "https://youtu.be/example"),
                extractedText: "Tokens, attention, embeddings, why context windows matter.",
                processing: .ready
            ),
            VaultItem(
                ownerId: userId,
                kind: .audio,
                source: .voice,
                title: "Idea: scrollvault for podcasts",
                extractedText: "voice memo about chunking transcripts and indexing per-paragraph",
                processing: .ready
            ),
        ]
    }
}
