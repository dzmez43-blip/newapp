#if canImport(SwiftUI)
import Foundation
import Observation
import AppCore
import AppServices

public enum OnboardingStep: Int, CaseIterable, Identifiable, Sendable {
    case welcome
    case capture
    case search
    case ready

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .welcome: "Save anything you scroll past"
        case .capture: "Tap, save, forget"
        case .search:  "Find by meaning"
        case .ready:   "You're all set"
        }
    }

    public var message: String {
        switch self {
        case .welcome: "TikToks, tweets, links, screenshots, voice memos. Your private vault."
        case .capture: "Share or paste anything into ScrollVault. We extract the text behind the scenes."
        case .search:  "Ask in plain English. \"That miso recipe.\" \"The apartment with the roof deck.\""
        case .ready:   "Your vault is ready. Save your first item now."
        }
    }

    public var icon: String {
        switch self {
        case .welcome: "sparkles"
        case .capture: "tray.and.arrow.down"
        case .search:  "magnifyingglass"
        case .ready:   "checkmark.seal.fill"
        }
    }
}

@MainActor
@Observable
public final class OnboardingViewModel {
    public var step: OnboardingStep = .welcome
    public var lastError: DomainError?
    public private(set) var isWorking = false

    private let auth: any AuthService
    private let analytics: any AnalyticsService

    public init(auth: any AuthService, analytics: any AnalyticsService) {
        self.auth = auth
        self.analytics = analytics
    }

    public func start() {
        analytics.track(.onboardingStarted)
    }

    /// Advance to the next step. On the last step, ensures an anonymous
    /// session exists so the user can capture immediately. Returns true
    /// when onboarding is complete.
    public func advance() async -> Bool {
        switch step {
        case .welcome:
            step = .capture
            return false
        case .capture:
            step = .search
            return false
        case .search:
            step = .ready
            return false
        case .ready:
            isWorking = true
            defer { isWorking = false }
            do {
                let state = await auth.currentState
                if state.user == nil {
                    _ = try await auth.signInAnonymously()
                    analytics.track(.signedIn(method: .anonymous))
                }
                analytics.track(.onboardingCompleted(stepsSeen: OnboardingStep.allCases.count))
                return true
            } catch let domain as DomainError {
                lastError = domain
                return false
            } catch {
                lastError = .unknown(error.localizedDescription)
                return false
            }
        }
    }
}
#endif
