import XCTest
@testable import AppCore

final class BM25Tests: XCTestCase {
    func test_bm25_findsExpectedDocument() {
        let owner: User.ID = "u1"
        let docs: [BM25.Document] = [
            .init(id: "1", tokens: SimpleTokenizer.tokenize("miso glazed salmon recipe")),
            .init(id: "2", tokens: SimpleTokenizer.tokenize("chocolate cake birthday")),
            .init(id: "3", tokens: SimpleTokenizer.tokenize("miso soup with tofu")),
        ]
        let index = BM25(documents: docs)
        let results = index.search(SimpleTokenizer.tokenize("miso recipe"))
        XCTAssertEqual(results.first?.0, "1")
        XCTAssertFalse(results.contains { $0.0 == "2" }, "irrelevant doc should not appear")
        _ = owner // silence unused
    }

    func test_bm25_emptyIndexReturnsEmpty() {
        let index = BM25(documents: [])
        XCTAssertTrue(index.search(["any"]).isEmpty)
    }

    func test_bm25_emptyQueryReturnsEmpty() {
        let docs: [BM25.Document] = [.init(id: "1", tokens: ["hello"])]
        XCTAssertTrue(BM25(documents: docs).search([]).isEmpty)
    }

    func test_tokenizer_splitsAndLowercases() {
        XCTAssertEqual(
            SimpleTokenizer.tokenize("Hello, World! 123"),
            ["hello", "world", "123"]
        )
    }

    func test_tokenizer_dropsShortTokens() {
        XCTAssertEqual(SimpleTokenizer.tokenize("a an the"), ["an", "the"])
    }
}
