import SwiftUI
import AppCore
import AppServices
import AppServicesLive
import DesignSystem

@main
struct ScrollVaultApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var router = AppRouter()

    private let env: AppEnvironment

    init() {
        // Configure SDKs before constructing services. Reads the public key
        // from the merged xcconfig (Info.plist key `RevenueCatPublicKey`).
        let revenueCatKey = Bundle.main.object(forInfoDictionaryKey: "RevenueCatPublicKey") as? String ?? ""
        LiveServices.configure(revenueCatPublicKey: revenueCatKey)
        self.env = LiveServices.makeEnvironment()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .environment(\.appEnvironment, env)
                .onAppear {
                    env.analytics.track(.appOpened)
                }
                .onOpenURL { url in
                    handleDeepLink(url)
                }
        }
    }

    private func handleDeepLink(_ url: URL) {
        // Email-link sign-in is the only deep link in v1.
        // Routes like `scrollvault://magiclink?email=…&link=…`.
        guard url.scheme == "scrollvault" else { return }
        env.log.info("deep link received", metadata: ["host": url.host ?? ""])
        // Hand off to a future SignInLinkCoordinator.
    }
}

/// UIApplicationDelegate stub. Right now we only need it so
/// `@UIApplicationDelegateAdaptor` exists for any future Firebase Messaging
/// or APN integration. Empty body keeps the door open.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        true
    }
}
