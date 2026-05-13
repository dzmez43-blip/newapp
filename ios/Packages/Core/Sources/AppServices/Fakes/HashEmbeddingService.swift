import Foundation
import AppCore

/// Deterministic, dependency-free embedding for tests and previews. It
/// produces vectors that are *similar* for similar bag-of-words and
/// *different* for unrelated text — good enough for ranking unit tests
/// without pulling in a model. Not a real embedding.
public final class HashEmbeddingService: EmbeddingService, @unchecked Sendable {
    public let provider: Embedding.Provider
    public let dimension: Int

    public init(provider: Embedding.Provider = .onDeviceNL, dimension: Int = 64) {
        self.provider = provider
        self.dimension = dimension
    }

    public func embed(_ text: String) async throws -> [Float] {
        var vec = [Float](repeating: 0, count: dimension)
        for token in SimpleTokenizer.tokenize(text) {
            let bucket = abs(token.hashValueDeterministic) % dimension
            vec[bucket] += 1
        }
        // L2-normalize so cosine similarity is well-behaved.
        let norm = vec.reduce(Float(0)) { $0 + $1 * $1 }.squareRoot()
        guard norm > 0 else { return vec }
        return vec.map { $0 / norm }
    }
}

private extension String {
    /// Stable across runs — String.hashValue is randomized, which would
    /// make tests flaky. FNV-1a is fine for our purposes.
    var hashValueDeterministic: Int {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in self.utf8 {
            hash ^= UInt64(byte)
            hash &*= 0x100000001b3
        }
        return Int(truncatingIfNeeded: hash)
    }
}
