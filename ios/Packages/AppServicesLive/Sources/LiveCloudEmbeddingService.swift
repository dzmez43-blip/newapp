import Foundation
import AppCore
import AppServices
import FirebaseFunctions

/// Cloud embedding service. Calls an `embedText` Firebase Function which
/// proxies to OpenAI. The iOS app never holds the OpenAI key.
///
/// The Function is expected to:
///   1. Hash the text (SHA-256), check Firestore cache, return cached vector
///      if hit (same content → same embedding regardless of user).
///   2. Otherwise call OpenAI, persist to cache, return.
public final class LiveCloudEmbeddingService: EmbeddingService, @unchecked Sendable {
    public let provider: Embedding.Provider
    public let dimension: Int

    private let functions: Functions
    private let model: String

    public init(
        functions: Functions = Functions.functions(),
        provider: Embedding.Provider = .openAITextSmall,
        model: String = "text-embedding-3-small",
        dimension: Int = 1536
    ) {
        self.functions = functions
        self.provider = provider
        self.model = model
        self.dimension = dimension
    }

    public func embed(_ text: String) async throws -> [Float] {
        let result = try await embedBatch([text])
        guard let first = result.first else {
            throw DomainError.backend("empty response from embedText")
        }
        return first
    }

    public func embedBatch(_ texts: [String]) async throws -> [[Float]] {
        let payload: [String: Any] = ["texts": texts, "model": model]
        do {
            let response = try await functions.httpsCallable("embedText").call(payload)
            guard
                let dict = response.data as? [String: Any],
                let raw = dict["vectors"] as? [[Double]]
            else {
                throw DomainError.decoding("embedText returned malformed payload")
            }
            return raw.map { $0.map(Float.init) }
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }
}
