import Foundation
import AppCore

/// Hybrid search fake. Uses BM25 + cosine over a hash-based embedding.
/// Good enough to drive UI tests for the SearchFeature and to verify the
/// fusion logic without any servers or models.
public final class InMemorySearchService: SearchService, @unchecked Sendable {
    private struct Indexed: Sendable {
        let item: VaultItem
        let tokens: [String]
        let vector: [Float]
    }

    private let index = Locked<[VaultItem.ID: Indexed]>([:])
    private let embedder: any EmbeddingService

    public init(embedder: any EmbeddingService = HashEmbeddingService()) {
        self.embedder = embedder
    }

    public func search(_ query: SearchQuery, ownedBy userId: User.ID) async throws -> [SearchResult] {
        let snapshot = index.read { Array($0.values) }
            .filter { $0.item.ownerId == userId && query.matches($0.item) }
        guard !snapshot.isEmpty else { return [] }

        let queryTokens = SimpleTokenizer.tokenize(query.text)
        let bm25 = BM25(documents: snapshot.map { .init(id: $0.item.id, tokens: $0.tokens) })
        let bm25Ranked = bm25.search(queryTokens, limit: 50).map { $0.0 }

        let vectorRanked: [VaultItem.ID]
        if !queryTokens.isEmpty {
            let qvec = try await embedder.embed(query.text)
            vectorRanked = snapshot
                .map { ($0.item.id, Embedding.cosine(qvec, $0.vector)) }
                .sorted { $0.1 > $1.1 }
                .prefix(50)
                .map { $0.0 }
        } else {
            vectorRanked = []
        }

        let fused = Ranking.reciprocalRankFusion(lists: [bm25Ranked, vectorRanked])
        let normalized = Ranking.normalize(fused)

        let byId = Dictionary(uniqueKeysWithValues: snapshot.map { ($0.item.id, $0.item) })
        return normalized.prefix(query.limit).compactMap { (id, score) in
            byId[id].map { SearchResult(item: $0, score: score) }
        }
    }

    public func index(_ item: VaultItem) async throws {
        let tokens = SimpleTokenizer.tokenize(item.searchableText)
        let vector = try await embedder.embed(item.searchableText)
        index.write { $0[item.id] = Indexed(item: item, tokens: tokens, vector: vector) }
    }

    public func deindex(_ itemId: VaultItem.ID) async throws {
        index.write { $0[itemId] = nil }
    }

    public func rebuild(ownedBy userId: User.ID) async throws {
        let stale = index.read {
            $0.values.filter { $0.item.ownerId == userId }.map(\.item)
        }
        index.write { dict in
            for item in stale { dict[item.id] = nil }
        }
        for item in stale { try await self.index(item) }
    }
}
