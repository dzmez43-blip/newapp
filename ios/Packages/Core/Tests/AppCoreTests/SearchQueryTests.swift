import XCTest
@testable import AppCore

final class SearchQueryTests: XCTestCase {
    private let owner: User.ID = "u1"

    func test_isEmpty_trueWhenNoFields() {
        XCTAssertTrue(SearchQuery(text: "  ").isEmpty)
        XCTAssertTrue(SearchQuery(text: "").isEmpty)
    }

    func test_isEmpty_falseWhenHasText() {
        XCTAssertFalse(SearchQuery(text: "miso").isEmpty)
    }

    func test_isEmpty_falseWhenHasFilter() {
        XCTAssertFalse(SearchQuery(text: "", kinds: [.image]).isEmpty)
    }

    func test_matches_kindFilter() {
        let q = SearchQuery(text: "x", kinds: [.image])
        XCTAssertTrue(q.matches(VaultItem(ownerId: owner, kind: .image)))
        XCTAssertFalse(q.matches(VaultItem(ownerId: owner, kind: .text)))
    }

    func test_matches_dateRangeFilter() {
        let now = Date()
        let yesterday = now.addingTimeInterval(-86_400)
        let q = SearchQuery(text: "x", dateRange: yesterday...now)
        XCTAssertTrue(q.matches(VaultItem(ownerId: owner, kind: .text, createdAt: now.addingTimeInterval(-3600))))
        XCTAssertFalse(q.matches(VaultItem(ownerId: owner, kind: .text, createdAt: now.addingTimeInterval(-86_400 * 3))))
    }

    func test_matches_tagsRequireOverlap() {
        let t1: Tag.ID = "t1"
        let t2: Tag.ID = "t2"
        let q = SearchQuery(text: "x", tags: [t1])
        XCTAssertTrue(q.matches(VaultItem(ownerId: owner, kind: .text, tags: [t1, t2])))
        XCTAssertFalse(q.matches(VaultItem(ownerId: owner, kind: .text, tags: [t2])))
    }
}
