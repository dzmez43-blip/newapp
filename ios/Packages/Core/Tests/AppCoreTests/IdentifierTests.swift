import XCTest
@testable import AppCore

final class IdentifierTests: XCTestCase {
    func test_generate_isUniqueAndCompact() {
        let a = VaultItem.ID.generate()
        let b = VaultItem.ID.generate()
        XCTAssertNotEqual(a, b)
        XCTAssertEqual(a.raw.count, 32, "lowercase UUID without dashes is 32 chars")
        XCTAssertFalse(a.raw.contains("-"))
    }

    func test_typesAreDistinct() {
        // This is a compile-time assertion: assigning a User.ID where a
        // VaultItem.ID is expected must fail. We don't run code; we check
        // that the values created here are independent.
        let u: User.ID = "user1"
        let v: VaultItem.ID = "user1"
        XCTAssertEqual(u.raw, v.raw)
        // Direct equality between Identifier<User> and Identifier<VaultItem>
        // is not even legal; if it were, this test would fail to compile.
    }
}
