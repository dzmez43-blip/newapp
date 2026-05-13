import Foundation

/// Pure ranking helpers used by SearchKit. Kept in AppCore so they are
/// trivially testable without any indexer state.
public enum Ranking {
    /// Reciprocal-rank fusion. Combines two ranked lists (e.g. cosine k-NN
    /// and BM25) into one. Items missing from a list contribute 0.
    ///
    /// Formula: score(i) = sum over lists L of 1 / (k + rank_L(i))
    /// where rank starts at 1 and `k` is conventionally 60.
    public static func reciprocalRankFusion(
        lists: [[VaultItem.ID]],
        k: Int = 60
    ) -> [(VaultItem.ID, Float)] {
        var scores: [VaultItem.ID: Float] = [:]
        let kf = Float(k)
        for list in lists {
            for (rankZeroBased, id) in list.enumerated() {
                let rank = Float(rankZeroBased + 1)
                scores[id, default: 0] += 1 / (kf + rank)
            }
        }
        return scores
            .map { ($0.key, $0.value) }
            .sorted { $0.1 > $1.1 }
    }

    /// Apply a simple recency boost in `[0, boostMax]`. Items captured today
    /// get the full boost; older items decay exponentially with `halfLifeDays`.
    public static func recencyBoost(
        capturedAt: Date,
        now: Date = Date(),
        halfLifeDays: Double = 30,
        boostMax: Float = 0.1
    ) -> Float {
        let ageDays = max(0, now.timeIntervalSince(capturedAt) / 86_400)
        let decay = pow(0.5, ageDays / halfLifeDays)
        return Float(decay) * boostMax
    }

    /// Normalize a list of (id, score) tuples to `[0, 1]` by dividing by max.
    public static func normalize(_ ranked: [(VaultItem.ID, Float)]) -> [(VaultItem.ID, Float)] {
        guard let max = ranked.map(\.1).max(), max > 0 else { return ranked }
        return ranked.map { ($0.0, $0.1 / max) }
    }
}
