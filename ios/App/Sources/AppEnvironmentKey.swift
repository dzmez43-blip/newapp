import SwiftUI
import AppCore
import AppServices

private struct AppEnvironmentKey: EnvironmentKey {
    static let defaultValue: AppEnvironment = .preview()
}

extension EnvironmentValues {
    /// The composed services. Set once at app launch by `ScrollVaultApp` and
    /// override in previews via `.environment(\.appEnvironment, .preview())`.
    public var appEnvironment: AppEnvironment {
        get { self[AppEnvironmentKey.self] }
        set { self[AppEnvironmentKey.self] = newValue }
    }
}
