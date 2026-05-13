#if canImport(SwiftUI)
import SwiftUI
import AppCore
import AppServices
import DesignSystem

public struct SettingsView: View {
    @State private var model: SettingsViewModel
    @State private var confirmDelete = false
    public var onUpgrade: () -> Void

    public init(model: SettingsViewModel, onUpgrade: @escaping () -> Void = {}) {
        _model = State(initialValue: model)
        self.onUpgrade = onUpgrade
    }

    public var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    LabeledContent("Email", value: model.user?.email ?? "Anonymous")
                    LabeledContent("User ID", value: model.user?.id.raw.prefix(8).description ?? "—")
                }
                .listRowBackground(Color.svSurface)

                Section("Subscription") {
                    LabeledContent("Tier", value: tierLabel)
                    if let expiresAt = model.status.expiresAt {
                        LabeledContent("Renews", value: dateString(expiresAt))
                    }
                    if !model.status.isActive {
                        Button("Upgrade to Pro") { onUpgrade() }
                            .foregroundStyle(Color.svBrand)
                    }
                    Button("Restore purchases") {
                        Task { await model.restorePurchases() }
                    }
                }
                .listRowBackground(Color.svSurface)

                Section("Privacy") {
                    Button("Sign out") { Task { await model.signOut() } }
                    Button("Delete account", role: .destructive) {
                        confirmDelete = true
                    }
                }
                .listRowBackground(Color.svSurface)

                Section {
                    LabeledContent("Version", value: "1.0.0 (M0)")
                    LabeledContent("App", value: AppInfo.name)
                }
                .listRowBackground(Color.svSurface)

                if let error = model.lastError {
                    SVErrorBanner(error: error, onDismiss: { model.lastError = nil })
                        .listRowBackground(Color.svBackground)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.svBackground)
            .navigationTitle("Settings")
        }
        .onAppear { model.onAppear() }
        .onDisappear { model.onDisappear() }
        .confirmationDialog(
            "Delete account?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete everything", role: .destructive) {
                Task { await model.deleteAccount() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes your vault, sync data, and account. This cannot be undone.")
        }
    }

    private var tierLabel: String {
        switch model.status.tier {
        case .free: "Free"
        case .proMonthly: "Pro Monthly"
        case .proAnnual: "Pro Annual"
        case .proLifetime: "Pro Lifetime"
        }
    }

    private func dateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

#Preview {
    let env = AppEnvironment.preview()
    return SettingsView(
        model: SettingsViewModel(
            auth: env.auth,
            subscriptions: env.subscriptions,
            analytics: env.analytics
        )
    )
}
#endif
