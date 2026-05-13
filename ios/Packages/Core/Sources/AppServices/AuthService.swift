import Foundation
import AppCore

/// The auth port. The app gets the current user as a stream so UI updates
/// automatically when sign-in state flips (e.g. anonymous → linked).
public protocol AuthService: Sendable {
    /// Stream of authentication states. Always emits the current value
    /// immediately on subscribe.
    var authState: AsyncStream<AuthState> { get }

    /// Snapshot of the current state. Useful at startup before the stream
    /// has had a chance to deliver.
    var currentState: AuthState { get async }

    /// Sign in anonymously. Used during onboarding so the user can capture
    /// items before deciding whether to create an account.
    func signInAnonymously() async throws -> User

    /// Sign in with Apple. The app passes the identity token + nonce
    /// already produced by `ASAuthorizationAppleIDProvider`.
    func signInWithApple(identityToken: Data, nonce: String) async throws -> User

    /// Send a magic-link email. Real implementation calls Firebase Auth.
    func sendEmailLink(to email: String, continueURL: URL) async throws

    /// Complete sign-in from a tapped email link.
    func signInWithEmailLink(email: String, link: URL) async throws -> User

    /// Sign out the current user. Anonymous users are removed entirely
    /// (their UID is unrecoverable); linked users are simply signed out.
    func signOut() async throws

    /// Permanently delete the current user, their auth record, and all
    /// data owned by them. Calls the `deleteAccount` cloud function.
    func deleteAccount() async throws
}

public enum AuthState: Hashable, Sendable {
    case unknown        // before the SDK has rehydrated
    case signedOut
    case signedIn(User)

    public var user: User? {
        if case .signedIn(let u) = self { return u }
        return nil
    }
}
