import XCTest
@testable import AppCore

final class RankingTests: XCTestCase {
    func test_rrf_mergesRanksAndPreservesTopItem() {
        let a: VaultItem.ID = "a"
        let b: VaultItem.ID = "b"
        let c: VaultItem.ID = "c"
        // a is rank 1 in both lists -> unambiguous winner.
        // b is rank 2 in both, c rank 3 in both.
        let lists = [
            [a, b, c],
            [a, b, c]
        ]
        let merged = Ranking.reciprocalRankFusion(lists: lists)
        XCTAssertEqual(merged.first?.0, a)
        XCTAssertEqual(merged.last?.0, c)
    }

    func test_rrf_handlesItemsMissingFromOneList() {
        let a: VaultItem.ID = "a"
        let b: VaultItem.ID = "b"
        let merged = Ranking.reciprocalRankFusion(lists: [[a, b], [a]])
        XCTAssertEqual(merged.first?.0, a)
    }

    func test_recencyBoost_decaysOverTime() {
        let now = Date()
        let recent = Ranking.recencyBoost(capturedAt: now, now: now)
        let old = Ranking.recencyBoost(capturedAt: now.addingTimeInterval(-86_400 * 60), now: now)
        XCTAssertGreaterThan(recent, old)
        XCTAssertLessThanOrEqual(recent, 0.1)
    }

    func test_normalize_scalesMaxToOne() {
        let a: VaultItem.ID = "a"
        let b: VaultItem.ID = "b"
        let normalized = Ranking.normalize([(a, 4), (b, 2)])
        XCTAssertEqual(normalized.first?.1, 1.0)
        XCTAssertEqual(normalized.last?.1, 0.5)
    }

    func test_normalize_safeOnEmpty() {
        XCTAssertTrue(Ranking.normalize([]).isEmpty)
    }
}
