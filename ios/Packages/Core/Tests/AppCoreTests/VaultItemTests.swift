import XCTest
@testable import AppCore

final class VaultItemTests: XCTestCase {
    private let owner: User.ID = "u1"

    func test_displayTitle_usesExplicitTitle() {
        let item = VaultItem(ownerId: owner, kind: .text, title: "Hello")
        XCTAssertEqual(item.displayTitle, "Hello")
    }

    func test_displayTitle_fallsBackToHost() {
        let item = VaultItem(
            ownerId: owner,
            kind: .link,
            sourceURL: URL(string: "https://example.com/path")
        )
        XCTAssertEqual(item.displayTitle, "example.com")
    }

    func test_displayTitle_fallsBackToExtractedText() {
        let item = VaultItem(
            ownerId: owner,
            kind: .image,
            extractedText: "Photo of a sunset over the bay"
        )
        XCTAssertEqual(item.displayTitle, "Photo of a sunset over the bay")
    }

    func test_displayTitle_fallsBackToKindDefault() {
        XCTAssertEqual(VaultItem(ownerId: owner, kind: .audio).displayTitle, "Voice memo")
    }

    func test_searchableText_concatenatesFields() {
        let item = VaultItem(
            ownerId: owner,
            kind: .link,
            title: "Recipe",
            note: "miso",
            sourceURL: URL(string: "https://example.com"),
            extractedText: "salmon"
        )
        let s = item.searchableText
        XCTAssertTrue(s.contains("Recipe"))
        XCTAssertTrue(s.contains("miso"))
        XCTAssertTrue(s.contains("salmon"))
        XCTAssertTrue(s.contains("example.com"))
    }

    func test_itemSourceDetection() {
        XCTAssertEqual(ItemSource.detect(from: URL(string: "https://www.tiktok.com/@x/video/1")), .tiktok)
        XCTAssertEqual(ItemSource.detect(from: URL(string: "https://x.com/user/status/1")), .twitter)
        XCTAssertEqual(ItemSource.detect(from: URL(string: "https://youtu.be/xyz")), .youtube)
        XCTAssertEqual(ItemSource.detect(from: URL(string: "https://example.com")), .web)
        XCTAssertEqual(ItemSource.detect(from: nil), .manual)
    }
}
