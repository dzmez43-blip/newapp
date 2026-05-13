import XCTest
@testable import AppCore

final class ValidatorsTests: XCTestCase {
    func test_tagName_trimsAndCollapsesWhitespace() throws {
        let r = try Validators.tagName("   miso   recipe  ").get()
        XCTAssertEqual(r, "miso recipe")
    }

    func test_tagName_rejectsEmpty() {
        XCTAssertEqual(Validators.tagName("   "), .failure(.validation(field: "tag", reason: "cannot be empty")))
    }

    func test_tagName_rejectsTooLong() {
        let raw = String(repeating: "a", count: 33)
        XCTAssertEqual(
            Validators.tagName(raw),
            .failure(.validation(field: "tag", reason: "must be 32 characters or fewer"))
        )
    }

    func test_url_acceptsHttps() throws {
        let url = try Validators.url("https://example.com/path").get()
        XCTAssertEqual(url.host, "example.com")
    }

    func test_url_rejectsSchemeAndEmptyHost() {
        XCTAssertNotNil(Validators.url("ftp://example.com").failureValue)
        XCTAssertNotNil(Validators.url("https://").failureValue)
        XCTAssertNotNil(Validators.url("not a url").failureValue)
    }

    func test_email_lowercasesAndValidates() throws {
        let e = try Validators.email("Hello@Example.COM").get()
        XCTAssertEqual(e, "hello@example.com")
        XCTAssertNotNil(Validators.email("nope").failureValue)
    }

    func test_note_capsAt10k() {
        let big = String(repeating: "a", count: 10_001)
        XCTAssertNotNil(Validators.note(big).failureValue)
        XCTAssertNil(Validators.note(String(repeating: "a", count: 10_000)).failureValue)
    }
}

private extension Result {
    var failureValue: Failure? {
        if case .failure(let f) = self { return f }
        return nil
    }
}
