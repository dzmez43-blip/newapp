import XCTest
@testable import AppCore
@testable import AppServices

final class InMemoryItemRepositoryTests: XCTestCase {
    private let owner: User.ID = "u-test"

    func test_upsert_thenFetch_returnsItem() async throws {
        let repo = InMemoryItemRepository()
        let item = VaultItem(ownerId: owner, kind: .text, title: "Hello")
        try await repo.upsert(item)
        let fetched = try await repo.fetch(item.id)
        XCTAssertEqual(fetched?.title, "Hello")
    }

    func test_softDelete_hidesFromFetchAndCount() async throws {
        let repo = InMemoryItemRepository()
        let item = VaultItem(ownerId: owner, kind: .text)
        try await repo.upsert(item)
        try await repo.softDelete(item.id)
        let fetched = try await repo.fetch(item.id)
        let count = try await repo.count(ownedBy: owner)
        XCTAssertNil(fetched)
        XCTAssertEqual(count, 0)
    }

    func test_softDelete_throwsForUnknown() async {
        let repo = InMemoryItemRepository()
        do {
            try await repo.softDelete("does-not-exist")
            XCTFail("expected throw")
        } catch let error as DomainError {
            XCTAssertEqual(error, .notFound)
        } catch {
            XCTFail("wrong error type: \(error)")
        }
    }

    func test_page_appliesFilterAndCursor() async throws {
        let repo = InMemoryItemRepository()
        for i in 0..<5 {
            try await repo.upsert(VaultItem(ownerId: owner, kind: i % 2 == 0 ? .text : .image, title: "i-\(i)"))
        }
        let firstPage = try await repo.page(ownedBy: owner, filter: .none, limit: 2, cursor: nil)
        XCTAssertEqual(firstPage.items.count, 2)
        XCTAssertNotNil(firstPage.next)

        let imagesOnly = try await repo.page(ownedBy: owner, filter: ItemFilter(kinds: [.image]), limit: 10, cursor: nil)
        XCTAssertTrue(imagesOnly.items.allSatisfy { $0.kind == .image })
    }

    func test_observeAll_emitsAfterUpserts() async throws {
        let repo = InMemoryItemRepository()
        let stream = repo.observeAll(ownedBy: owner)
        var iterator = stream.makeAsyncIterator()

        // Initial empty
        let first = await iterator.next()
        XCTAssertEqual(first?.count, 0)

        try await repo.upsert(VaultItem(ownerId: owner, kind: .text, title: "first"))
        let second = await iterator.next()
        XCTAssertEqual(second?.count, 1)
        XCTAssertEqual(second?.first?.title, "first")
    }
}
