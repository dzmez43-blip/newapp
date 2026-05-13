import Foundation
import AppCore
import AppServices
import FirebaseAuth
import FirebaseFunctions

public final class LiveAuthService: AuthService, @unchecked Sendable {
    private let auth: Auth
    private let functions: Functions
    private let broadcaster = AuthBroadcaster()
    private let listenerHandle: AuthStateDidChangeListenerHandle?

    public init(auth: Auth = Auth.auth(), functions: Functions = Functions.functions()) {
        self.auth = auth
        self.functions = functions

        // Capture the broadcaster locally so the closure does not capture
        // `self` before init returns.
        let broadcaster = self.broadcaster
        self.listenerHandle = auth.addStateDidChangeListener { _, firebaseUser in
            let state: AuthState
            if let firebaseUser {
                state = .signedIn(LiveAuthService.user(from: firebaseUser))
            } else {
                state = .signedOut
            }
            broadcaster.send(state)
        }
    }

    deinit {
        if let listenerHandle { auth.removeStateDidChangeListener(listenerHandle) }
    }

    public var authState: AsyncStream<AuthState> { broadcaster.subscribe() }

    public var currentState: AuthState {
        get async {
            if let user = auth.currentUser {
                return .signedIn(Self.user(from: user))
            }
            return .signedOut
        }
    }

    public func signInAnonymously() async throws -> User {
        do {
            let result = try await auth.signInAnonymously()
            return Self.user(from: result.user)
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func signInWithApple(identityToken: Data, nonce: String) async throws -> User {
        guard let token = String(data: identityToken, encoding: .utf8) else {
            throw DomainError.validation(field: "identityToken", reason: "not utf8")
        }
        let credential = OAuthProvider.appleCredential(
            withIDToken: token,
            rawNonce: nonce,
            fullName: nil
        )
        do {
            // If we are anonymous, link instead of replace so capture history
            // carries forward.
            if let current = auth.currentUser, current.isAnonymous {
                let result = try await current.link(with: credential)
                return Self.user(from: result.user)
            }
            let result = try await auth.signIn(with: credential)
            return Self.user(from: result.user)
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func sendEmailLink(to email: String, continueURL: URL) async throws {
        let actionSettings = ActionCodeSettings()
        actionSettings.url = continueURL
        actionSettings.handleCodeInApp = true
        actionSettings.setIOSBundleID(AppInfo.bundleIdentifier)
        do {
            try await auth.sendSignInLink(toEmail: email, actionCodeSettings: actionSettings)
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func signInWithEmailLink(email: String, link: URL) async throws -> User {
        let linkString = link.absoluteString
        guard auth.isSignIn(withEmailLink: linkString) else {
            throw DomainError.validation(field: "link", reason: "not a valid sign-in link")
        }
        do {
            let result = try await auth.signIn(withEmail: email, link: linkString)
            return Self.user(from: result.user)
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func signOut() async throws {
        do {
            try auth.signOut()
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func deleteAccount() async throws {
        do {
            // Server-side delete (data first), then auth record.
            _ = try await functions.httpsCallable("deleteAccount").call()
            try await auth.currentUser?.delete()
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    private static func user(from firebaseUser: FirebaseAuth.User) -> AppCore.User {
        AppCore.User(
            id: User.ID(firebaseUser.uid),
            displayName: firebaseUser.displayName,
            email: firebaseUser.email,
            isAnonymous: firebaseUser.isAnonymous,
            createdAt: firebaseUser.metadata.creationDate ?? Date(),
            subscription: .free // resolved separately by SubscriptionService
        )
    }
}

/// Tiny multicast for AuthState. Mirrors AsyncBroadcaster from AppServices
/// but kept here so AppServicesLive doesn't import the test fakes.
private final class AuthBroadcaster: @unchecked Sendable {
    private struct Subscriber {
        let id: UUID
        let continuation: AsyncStream<AuthState>.Continuation
    }
    private let lock = NSLock()
    private var subscribers: [Subscriber] = []
    private var lastValue: AuthState = .unknown

    func subscribe() -> AsyncStream<AuthState> {
        AsyncStream { continuation in
            let sub = Subscriber(id: UUID(), continuation: continuation)
            lock.lock(); subscribers.append(sub); let replay = lastValue; lock.unlock()
            continuation.yield(replay)
            continuation.onTermination = { [weak self] _ in
                guard let self else { return }
                self.lock.lock()
                self.subscribers.removeAll { $0.id == sub.id }
                self.lock.unlock()
            }
        }
    }

    func send(_ state: AuthState) {
        lock.lock()
        lastValue = state
        let subs = subscribers
        lock.unlock()
        for sub in subs { sub.continuation.yield(state) }
    }
}
