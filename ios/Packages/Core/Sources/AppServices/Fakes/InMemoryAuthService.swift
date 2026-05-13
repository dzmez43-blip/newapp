import Foundation
import AppCore

public final class InMemoryAuthService: AuthService, @unchecked Sendable {
    private let broadcaster = AsyncBroadcaster<AuthState>(replayLast: true)
    private let state = Locked<AuthState>(.signedOut)

    public init(initial: AuthState = .signedOut) {
        state.write { $0 = initial }
        broadcaster.send(initial)
    }

    public var authState: AsyncStream<AuthState> { broadcaster.subscribe() }

    public var currentState: AuthState {
        get async { state.read { $0 } }
    }

    public func signInAnonymously() async throws -> User {
        let user = User(
            id: .generate(),
            isAnonymous: true,
            createdAt: Date(),
            subscription: .free
        )
        update(.signedIn(user))
        return user
    }

    public func signInWithApple(identityToken: Data, nonce: String) async throws -> User {
        let user = User(
            id: .generate(),
            displayName: "Test User",
            email: "test@example.com",
            isAnonymous: false,
            createdAt: Date(),
            subscription: .free
        )
        update(.signedIn(user))
        return user
    }

    public func sendEmailLink(to email: String, continueURL: URL) async throws {
        // No-op in the fake; the email-link test path uses signInWithEmailLink directly.
    }

    public func signInWithEmailLink(email: String, link: URL) async throws -> User {
        let user = User(
            id: .generate(),
            email: email,
            isAnonymous: false,
            createdAt: Date(),
            subscription: .free
        )
        update(.signedIn(user))
        return user
    }

    public func signOut() async throws {
        update(.signedOut)
    }

    public func deleteAccount() async throws {
        update(.signedOut)
    }

    /// Test helper: directly set the signed-in user (e.g. preview a Pro user).
    public func _setUser(_ user: User?) {
        update(user.map(AuthState.signedIn) ?? .signedOut)
    }

    private func update(_ next: AuthState) {
        state.write { $0 = next }
        broadcaster.send(next)
    }
}
