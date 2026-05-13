import XCTest
@testable import AppCore

final class EmbeddingTests: XCTestCase {
    func test_cosine_identicalVectorsIsOne() {
        let v: [Float] = [1, 2, 3]
        XCTAssertEqual(Embedding.cosine(v, v), 1.0, accuracy: 1e-5)
    }

    func test_cosine_oppositeVectorsIsMinusOne() {
        let a: [Float] = [1, 0]
        let b: [Float] = [-1, 0]
        XCTAssertEqual(Embedding.cosine(a, b), -1.0, accuracy: 1e-5)
    }

    func test_cosine_orthogonalIsZero() {
        let a: [Float] = [1, 0]
        let b: [Float] = [0, 1]
        XCTAssertEqual(Embedding.cosine(a, b), 0.0, accuracy: 1e-5)
    }

    func test_cosine_mismatchedLengthReturnsZero() {
        XCTAssertEqual(Embedding.cosine([1, 2], [1, 2, 3]), 0)
    }

    func test_cosine_zeroVectorReturnsZero() {
        XCTAssertEqual(Embedding.cosine([0, 0], [1, 1]), 0)
    }
}
