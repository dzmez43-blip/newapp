//  AdminView.swift
//  Lumen
//
//  Hidden admin screen reachable only via the 7-tap easter egg.
//   - Stripe (publishable + secret) and RevenueCat keys -> Keychain ONLY.
//   - Sandbox / Production environment toggle.
//   - QA helpers: simulate next purchase failure, simulate journal IO failure,
//     toggle premium for testing.

import SwiftUI

struct AdminView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var admin: AdminConfig
    @EnvironmentObject private var journal: JournalService
    @EnvironmentObject private var purchase: MockPurchaseService
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var router: Router

    @State private var stripePub: String = ""
    @State private var stripeSecret: String = ""
    @State private var revenueCat: String = ""
    @State private var revealStripeSecret = false
    @State private var revealRevenueCat = false
    @State private var saving = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                if !admin.isAdminUnlocked {
                    locked
                } else {
                    environmentCard
                    keysCard
                    qaCard
                    dangerCard
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle("Admin")
        .navigationBarTitleDisplayMode(.inline)
        .task { loadKeys() }
    }

    // MARK: - Locked

    private var locked: some View {
        EmptyState(
            systemImage: "lock.shield",
            title: "Admin locked",
            message: "Tap the version label on the Profile screen 7 times to unlock."
        )
    }

    // MARK: - Environment

    private var environmentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Environment")
                .font(LumenFont.headline)
                .foregroundStyle(theme.textPrimary)

            HStack(spacing: 0) {
                ForEach(BillingEnvironment.allCases) { env in
                    let selected = admin.environment == env
                    Button {
                        Haptics.play(.selection)
                        withAnimation(.easeInOut(duration: 0.18)) {
                            admin.environment = env
                        }
                    } label: {
                        Text(env.label)
                            .font(LumenFont.callout)
                            .foregroundStyle(selected ? theme.bgElevated : theme.textPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                selected ? theme.accent : Color.clear
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable(scale: 0.97, haptic: .selection))
                }
            }
            .padding(4)
            .background(theme.bgInset)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Text(admin.environment == .sandbox
                 ? "Sandbox keys & receipts are used. Safe for testing."
                 : "Live keys will be used. Real money will move.")
                .font(LumenFont.caption)
                .foregroundStyle(admin.environment == .sandbox ? theme.textSecondary : theme.warning)
        }
        .padding(16)
        .glass()
    }

    // MARK: - Keys

    private var keysCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: "key.fill").foregroundStyle(theme.accent)
                Text("Keys")
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("Keychain only")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(theme.success.opacity(0.18))
                    .foregroundStyle(theme.success)
                    .clipShape(Capsule())
            }

            keyField(
                label: "Stripe — Publishable",
                placeholder: "pk_live_… / pk_test_…",
                text: $stripePub,
                isSecret: false,
                onClear: { try? admin.clearKey(.stripePublishableKey); stripePub = "" }
            )

            keyField(
                label: "Stripe — Secret",
                placeholder: "sk_live_… / sk_test_…",
                text: $stripeSecret,
                isSecret: true,
                isRevealed: $revealStripeSecret,
                onClear: { try? admin.clearKey(.stripeSecretKey); stripeSecret = "" }
            )

            keyField(
                label: "RevenueCat",
                placeholder: "appl_…",
                text: $revenueCat,
                isSecret: true,
                isRevealed: $revealRevenueCat,
                onClear: { try? admin.clearKey(.revenueCatKey); revenueCat = "" }
            )

            PrimaryButton(
                "Save to Keychain",
                kind: .filled,
                isLoading: saving,
                isEnabled: hasChanges,
                haptic: .success
            ) {
                Task { await saveKeys() }
            }
        }
        .padding(16)
        .glass()
    }

    private func keyField(
        label: String,
        placeholder: String,
        text: Binding<String>,
        isSecret: Bool,
        isRevealed: Binding<Bool>? = nil,
        onClear: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(LumenFont.caption)
                .foregroundStyle(theme.textTertiary)
            HStack(spacing: 8) {
                Group {
                    if isSecret, !(isRevealed?.wrappedValue ?? false) {
                        SecureField(placeholder, text: text)
                    } else {
                        TextField(placeholder, text: text)
                    }
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(LumenFont.body.monospaced())
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(theme.bgElevated)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(theme.separator, lineWidth: 1)
                )

                if isSecret, let isRevealed {
                    Button {
                        Haptics.play(.selection)
                        isRevealed.wrappedValue.toggle()
                    } label: {
                        Image(systemName: isRevealed.wrappedValue ? "eye.slash" : "eye")
                            .foregroundStyle(theme.textSecondary)
                            .padding(8)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable(scale: 0.92, haptic: .selection))
                    .accessibilityLabel(isRevealed.wrappedValue ? "Hide value" : "Show value")
                }

                Button(action: {
                    Haptics.play(.warning)
                    onClear()
                }) {
                    Image(systemName: "trash")
                        .foregroundStyle(theme.danger)
                        .padding(8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable(scale: 0.92, haptic: .warning))
                .accessibilityLabel("Clear \(label)")
            }
        }
    }

    // MARK: - QA

    private var qaCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "ladybug.fill").foregroundStyle(theme.warning)
                Text("QA")
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
            }

            qaRow("Fail next purchase",
                  detail: "Forces the next purchase attempt to fail. Used to verify the error banner.",
                  on: Binding(
                    get: { purchase.nextPurchaseShouldFail },
                    set: { purchase.nextPurchaseShouldFail = $0 }
                  ))

            qaRow("Fail journal save / fetch",
                  detail: "Forces JournalService to throw on the next call.",
                  on: Binding(
                    get: { journal.simulateFailure },
                    set: { journal.simulateFailure = $0 }
                  ))

            HStack(spacing: 10) {
                PrimaryButton("Toggle premium", kind: .tinted, haptic: .selection) {
                    purchase._debugSetPremium(!purchase.isPremium)
                }
                PrimaryButton("Show paywall", kind: .ghost, haptic: .selection) {
                    router.presentPaywall = true
                }
            }
        }
        .padding(16)
        .glass()
    }

    private func qaRow(_ title: String, detail: String, on: Binding<Bool>) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(LumenFont.body).foregroundStyle(theme.textPrimary)
                Text(detail).font(LumenFont.caption).foregroundStyle(theme.textSecondary)
            }
            Spacer()
            Toggle("", isOn: on)
                .labelsHidden()
                .tint(theme.accent)
        }
    }

    private var dangerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(theme.danger)
                Text("Danger zone")
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
            }
            PrimaryButton("Lock admin", kind: .destructive, haptic: .warning) {
                admin.isAdminUnlocked = false
                router.popToRoot(.profile)
            }
        }
        .padding(16)
        .glass()
    }

    // MARK: - Logic

    private var hasChanges: Bool {
        stripePub    != admin.key(.stripePublishableKey) ||
        stripeSecret != admin.key(.stripeSecretKey)      ||
        revenueCat   != admin.key(.revenueCatKey)
    }

    private func loadKeys() {
        stripePub    = admin.key(.stripePublishableKey)
        stripeSecret = admin.key(.stripeSecretKey)
        revenueCat   = admin.key(.revenueCatKey)
    }

    private func saveKeys() async {
        saving = true
        defer { saving = false }
        do {
            try admin.setKey(stripePub.trimmingCharacters(in: .whitespacesAndNewlines),
                             for: .stripePublishableKey)
            try admin.setKey(stripeSecret.trimmingCharacters(in: .whitespacesAndNewlines),
                             for: .stripeSecretKey)
            try admin.setKey(revenueCat.trimmingCharacters(in: .whitespacesAndNewlines),
                             for: .revenueCatKey)
            app.showSuccess("Keys saved to Keychain")
        } catch {
            app.showError("Couldn't save keys: \(error.localizedDescription)")
        }
    }
}
