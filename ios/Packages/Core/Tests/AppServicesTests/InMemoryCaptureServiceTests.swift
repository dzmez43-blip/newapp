import XCTest
@testable import AppCore
@testable import AppServices

final class InMemoryCaptureServiceTests: XCTestCase {
    private let owner: User.ID = "u-test"

    func test_captureURL_runsExtractionAndIndexing() async throws {
        let items = InMemoryItemRepository()
        let extraction = InMemoryExtractionService()
        let storage = InMemoryStorageService()
        let search = InMemorySearchService()
        let capture = InMemoryCaptureService(
            items: items, extraction: extraction, search: search, storage: storage
        )

        let item = try await capture.capture(
            .url(URL(string: "https://www.tiktok.com/@chef/video/recipe")!, note: "good one"),
            ownedBy: owner
        )

        XCTAssertEqual(item.processing, .ready)
        XCTAssertEqual(item.source, .tiktok)
        XCTAssertNotNil(item.extractedText)

        let fetched = try await items.fetch(item.id)
        XCTAssertEqual(fetched?.processing, .ready)

        let results = try await search.search(SearchQuery(text: "tiktok"), ownedBy: owner)
        XCTAssertFalse(results.isEmpty)
    }

    func test_captureImage_uploadsAndRunsOcr() async throws {
        let items = InMemoryItemRepository()
        let extraction = InMemoryExtractionService()
        let storage = InMemoryStorageService()
        let search = InMemorySearchService()
        let capture = InMemoryCaptureService(
            items: items, extraction: extraction, search: search, storage: storage
        )

        let pngLike = Data([0x89, 0x50, 0x4E, 0x47, 0x00, 0x00, 0x00, 0x00])
        let item = try await capture.capture(.image(pngLike, note: nil), ownedBy: owner)

        XCTAssertNotNil(item.storagePath)
        XCTAssertTrue(item.storagePath?.hasPrefix("users/\(owner.raw)/") ?? false)
        XCTAssertNotNil(item.extractedText)
    }

    func test_captureText_indexesForSearch() async throws {
        let items = InMemoryItemRepository()
        let search = InMemorySearchService()
        let capture = InMemoryCaptureService(
            items: items,
            extraction: InMemoryExtractionService(),
            search: search,
            storage: InMemoryStorageService()
        )

        _ = try await capture.capture(.text("Recipe for miso glazed salmon", note: nil), ownedBy: owner)
        let results = try await search.search(SearchQuery(text: "miso"), ownedBy: owner)
        XCTAssertFalse(results.isEmpty)
    }
}
