import XCTest
@testable import AppCore
@testable import AppServices

final class InMemorySearchServiceTests: XCTestCase {
    private let owner: User.ID = "u-test"

    func test_search_findsBySemanticAndLexicalSignals() async throws {
        let search = InMemorySearchService()
        let items = [
            VaultItem(ownerId: owner, kind: .text, title: "Miso glazed salmon recipe", extractedText: "miso mirin sake sugar salmon"),
            VaultItem(ownerId: owner, kind: .text, title: "Chocolate cake", extractedText: "flour cocoa sugar butter"),
            VaultItem(ownerId: owner, kind: .text, title: "Brooklyn apartment search", extractedText: "exposed brick roof deck"),
        ]
        for item in items { try await search.index(item) }

        let results = try await search.search(SearchQuery(text: "miso recipe"), ownedBy: owner)
        XCTAssertGreaterThan(results.count, 0)
        XCTAssertEqual(results.first?.item.title, "Miso glazed salmon recipe")
    }

    func test_search_respectsOwner() async throws {
        let search = InMemorySearchService()
        let other: User.ID = "u-other"
        try await search.index(VaultItem(ownerId: other, kind: .text, extractedText: "miso recipe"))
        let results = try await search.search(SearchQuery(text: "miso"), ownedBy: owner)
        XCTAssertTrue(results.isEmpty)
    }

    func test_search_respectsKindFilter() async throws {
        let search = InMemorySearchService()
        try await search.index(VaultItem(ownerId: owner, kind: .text, extractedText: "miso recipe"))
        try await search.index(VaultItem(ownerId: owner, kind: .video, extractedText: "miso recipe"))

        let results = try await search.search(SearchQuery(text: "miso", kinds: [.video]), ownedBy: owner)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.item.kind, .video)
    }

    func test_deindex_removesFromResults() async throws {
        let search = InMemorySearchService()
        let item = VaultItem(ownerId: owner, kind: .text, extractedText: "miso recipe")
        try await search.index(item)
        try await search.deindex(item.id)
        let results = try await search.search(SearchQuery(text: "miso"), ownedBy: owner)
        XCTAssertTrue(results.isEmpty)
    }
}
