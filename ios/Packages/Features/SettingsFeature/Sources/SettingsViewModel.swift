#if canImport(SwiftUI)
import Foundation
import Observation
import AppCore
import AppServices

@MainActor
@Observable
public final class SettingsViewModel {
    public var status: SubscriptionStatus = .free
    public var user: User?
    public var lastError: DomainError?
    public var isWorking = false

    private let auth: any AuthService
    private let subscriptions: any SubscriptionService
    private let analytics: any AnalyticsService
    private var statusTask: Task<Void, Never>?
    private var authTask: Task<Void, Never>?

    public init(
        auth: any AuthService,
        subscriptions: any SubscriptionService,
        analytics: any AnalyticsService
    ) {
        self.auth = auth
        self.subscriptions = subscriptions
        self.analytics = analytics
    }

    public func onAppear() {
        if statusTask == nil {
            statusTask = Task { [subscriptions] in
                for await s in subscriptions.status {
                    await MainActor.run { self.status = s }
                }
            }
        }
        if authTask == nil {
            authTask = Task { [auth] in
                for await state in auth.authState {
                    await MainActor.run { self.user = state.user }
                }
            }
        }
    }

    public func onDisappear() {
        statusTask?.cancel(); statusTask = nil
        authTask?.cancel();   authTask = nil
    }

    public func signOut() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await auth.signOut()
            analytics.track(.signedOut)
        } catch let error as DomainError {
            lastError = error
        } catch {
            lastError = .unknown(error.localizedDescription)
        }
    }

    public func deleteAccount() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await auth.deleteAccount()
            analytics.track(.accountDeleted)
        } catch let error as DomainError {
            lastError = error
        } catch {
            lastError = .unknown(error.localizedDescription)
        }
    }

    public func restorePurchases() async {
        isWorking = true
        defer { isWorking = false }
        do {
            _ = try await subscriptions.restore()
            analytics.track(.restorePurchases)
        } catch let error as DomainError {
            lastError = error
        } catch {
            lastError = .unknown(error.localizedDescription)
        }
    }
}
#endif
