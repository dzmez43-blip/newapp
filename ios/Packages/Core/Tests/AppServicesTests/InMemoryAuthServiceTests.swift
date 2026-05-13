import XCTest
@testable import AppCore
@testable import AppServices

final class InMemoryAuthServiceTests: XCTestCase {
    func test_signInAnonymously_emitsSignedIn() async throws {
        let auth = InMemoryAuthService()
        var iterator = auth.authState.makeAsyncIterator()

        // Replayed initial state.
        let initial = await iterator.next()
        XCTAssertEqual(initial, .signedOut)

        let user = try await auth.signInAnonymously()
        XCTAssertTrue(user.isAnonymous)

        let next = await iterator.next()
        XCTAssertEqual(next?.user?.id, user.id)
    }

    func test_signOut_clearsUser() async throws {
        let auth = InMemoryAuthService(initial: .signedIn(.previewUser))
        try await auth.signOut()
        let state = await auth.currentState
        XCTAssertEqual(state, .signedOut)
    }
}
