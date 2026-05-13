import Foundation
import AppCore

/// Turn text into an embedding vector. Two implementations exist:
/// `OnDeviceEmbeddingService` (NaturalLanguage) and `CloudEmbeddingService`
/// (OpenAI via our Functions proxy). The `SearchService` decides which to
/// call based on entitlement and connectivity.
public protocol EmbeddingService: Sendable {
    var provider: Embedding.Provider { get }
    var dimension: Int { get }

    /// Embed a single string.
    func embed(_ text: String) async throws -> [Float]

    /// Batch entry point — use when indexing many items at once. Default
    /// implementation simply calls `embed` per item, but live services can
    /// override to use a real batch endpoint for a 5–10x speedup.
    func embedBatch(_ texts: [String]) async throws -> [[Float]]
}

public extension EmbeddingService {
    func embedBatch(_ texts: [String]) async throws -> [[Float]] {
        var result: [[Float]] = []
        result.reserveCapacity(texts.count)
        for text in texts {
            try Task.checkCancellation()
            result.append(try await embed(text))
        }
        return result
    }
}
