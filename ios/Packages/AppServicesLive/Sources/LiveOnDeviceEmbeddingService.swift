import Foundation
import AppCore
import AppServices

#if canImport(NaturalLanguage)
import NaturalLanguage
#endif

/// On-device embedding service backed by `NLContextualEmbedding`. Falls back
/// to a hash-based embedding when the language model isn't available (e.g.
/// older OS, region without the model downloaded).
public final class LiveOnDeviceEmbeddingService: EmbeddingService, @unchecked Sendable {
    public let provider: Embedding.Provider = .onDeviceNL
    public let dimension: Int

    #if canImport(NaturalLanguage)
    private let embedding: NLContextualEmbedding?
    #endif

    public init(language: String = "en") {
        #if canImport(NaturalLanguage)
        if #available(iOS 17.0, macOS 14.0, *),
           let nl = NLContextualEmbedding(language: NLLanguage(rawValue: language)) {
            // Force the model to load if it isn't yet. Loading is async-ish;
            // the synchronous `load()` blocks but is fast on subsequent calls.
            try? nl.load()
            self.embedding = nl
            self.dimension = nl.dimension
            return
        }
        self.embedding = nil
        #endif
        self.dimension = 512
    }

    public func embed(_ text: String) async throws -> [Float] {
        #if canImport(NaturalLanguage)
        if #available(iOS 17.0, macOS 14.0, *),
           let embedding,
           let result = try? embedding.embeddingResult(for: text, language: nil) {
            // Pool token vectors into one document vector by mean-pooling.
            var pooled = [Double](repeating: 0, count: dimension)
            var count = 0
            result.enumerateTokenVectors(in: text.startIndex..<text.endIndex) { vector, _ in
                guard vector.count == self.dimension else { return true }
                for i in 0..<self.dimension { pooled[i] += vector[i] }
                count += 1
                return true
            }
            guard count > 0 else { return [Float](repeating: 0, count: dimension) }
            var floats = pooled.map { Float($0 / Double(count)) }
            // L2-normalize so cosine is well-behaved.
            let norm = floats.reduce(Float(0)) { $0 + $1 * $1 }.squareRoot()
            if norm > 0 { for i in 0..<floats.count { floats[i] /= norm } }
            return floats
        }
        #endif
        // Fallback: deterministic hash embedding so search at least works.
        return try await HashEmbeddingService(provider: .onDeviceNL, dimension: dimension).embed(text)
    }
}
