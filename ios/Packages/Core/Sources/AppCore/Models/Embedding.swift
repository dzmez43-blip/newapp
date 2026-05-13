import Foundation

/// A vector embedding tied to a VaultItem. We may store both an on-device
/// and a cloud embedding for the same item; they have different dimensions
/// and the search path picks the matching one.
public struct Embedding: Hashable, Sendable, Codable {
    public enum Provider: String, Hashable, Sendable, Codable {
        case onDeviceNL          // NLContextualEmbedding, 512-dim
        case openAITextSmall     // text-embedding-3-small, 1536-dim
        case openAITextLarge     // text-embedding-3-large, 3072-dim
    }

    public var itemId: VaultItem.ID
    public var provider: Provider
    public var dimension: Int
    public var values: [Float]

    /// Hash of the source text. Lets the backend skip re-embedding identical
    /// content across users (privacy-preserving cache key — hash only).
    public var contentHash: String

    public var createdAt: Date

    public init(
        itemId: VaultItem.ID,
        provider: Provider,
        dimension: Int,
        values: [Float],
        contentHash: String,
        createdAt: Date = Date()
    ) {
        self.itemId = itemId
        self.provider = provider
        self.dimension = dimension
        self.values = values
        self.contentHash = contentHash
        self.createdAt = createdAt
    }
}

public extension Embedding {
    /// Cosine similarity in `[-1, 1]`. Returns 0 for mismatched or zero
    /// vectors rather than throwing — callers usually want graceful degradation.
    static func cosine(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        var dot: Float = 0
        var na: Float = 0
        var nb: Float = 0
        for i in 0..<a.count {
            dot += a[i] * b[i]
            na  += a[i] * a[i]
            nb  += b[i] * b[i]
        }
        guard na > 0, nb > 0 else { return 0 }
        return dot / (na.squareRoot() * nb.squareRoot())
    }
}
