import Foundation

/// Tiny BM25 implementation for the lexical leg of the hybrid index.
/// We keep this in AppCore (no Apple framework deps) so the same code runs
/// on iOS and on Linux for tests. It is *not* a replacement for a serious
/// search engine — it is intentionally small, fast, and predictable.
public struct BM25 {
    public struct Document: Hashable, Sendable {
        public let id: VaultItem.ID
        public let tokens: [String]
        public init(id: VaultItem.ID, tokens: [String]) {
            self.id = id
            self.tokens = tokens
        }
    }

    public let k1: Float
    public let b: Float

    private let documents: [Document]
    private let docLengths: [VaultItem.ID: Int]
    private let avgDocLength: Float
    private let documentFrequency: [String: Int]
    private let inverseIndex: [String: [VaultItem.ID: Int]] // term -> doc -> termFreq

    public init(documents: [Document], k1: Float = 1.5, b: Float = 0.75) {
        self.k1 = k1
        self.b = b
        self.documents = documents

        var lengths: [VaultItem.ID: Int] = [:]
        var df: [String: Int] = [:]
        var inv: [String: [VaultItem.ID: Int]] = [:]
        var totalLength = 0

        for doc in documents {
            lengths[doc.id] = doc.tokens.count
            totalLength += doc.tokens.count
            var seenInDoc = Set<String>()
            var tf: [String: Int] = [:]
            for token in doc.tokens {
                tf[token, default: 0] += 1
                if !seenInDoc.contains(token) {
                    df[token, default: 0] += 1
                    seenInDoc.insert(token)
                }
            }
            for (term, count) in tf {
                inv[term, default: [:]][doc.id] = count
            }
        }

        self.docLengths = lengths
        self.documentFrequency = df
        self.inverseIndex = inv
        self.avgDocLength = documents.isEmpty
            ? 0
            : Float(totalLength) / Float(documents.count)
    }

    /// Returns documents ranked by BM25 score, descending. Tokens are
    /// matched case-sensitively — caller is expected to lowercase first.
    public func search(_ tokens: [String], limit: Int = 50) -> [(VaultItem.ID, Float)] {
        guard !documents.isEmpty, !tokens.isEmpty else { return [] }
        let n = Float(documents.count)
        var scores: [VaultItem.ID: Float] = [:]

        for term in tokens {
            guard let postings = inverseIndex[term] else { continue }
            let dfT = Float(documentFrequency[term] ?? 0)
            // BM25 IDF (with +1 smoothing to avoid negatives for very common terms).
            let idf = log(((n - dfT + 0.5) / (dfT + 0.5)) + 1)
            for (docId, tf) in postings {
                let length = Float(docLengths[docId] ?? 0)
                let denom = Float(tf) + k1 * (1 - b + b * (length / max(avgDocLength, 1)))
                let numer = Float(tf) * (k1 + 1)
                scores[docId, default: 0] += idf * (numer / max(denom, .leastNonzeroMagnitude))
            }
        }

        return scores
            .map { ($0.key, $0.value) }
            .sorted { $0.1 > $1.1 }
            .prefix(limit)
            .map { $0 }
    }
}

/// Trivial, stable tokenizer. Lowercase, split on non-alphanumerics, drop
/// tokens shorter than 2 chars. Good enough for v1; replace later with
/// `NLTokenizer` (iOS) for proper word segmentation including CJK.
public enum SimpleTokenizer {
    public static func tokenize(_ text: String) -> [String] {
        text.lowercased()
            .unicodeScalars
            .split { !$0.properties.isAlphabetic && !($0.value >= 0x30 && $0.value <= 0x39) }
            .map { String(String.UnicodeScalarView($0)) }
            .filter { $0.count >= 2 }
    }
}
