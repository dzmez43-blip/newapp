//  ProfileView.swift
//  Lumen
//
//  Account / settings landing screen. The version label at the bottom is the
//  Easter egg: 7 taps -> unlock Admin and push the AdminView.

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var purchase: MockPurchaseService
    @EnvironmentObject private var admin: AdminConfig
    @EnvironmentObject private var app: AppState

    @State private var versionTapCount: Int = 0
    @State private var versionResetTask: Task<Void, Never>?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 18) {
                premiumCard
                settingsList
                Spacer(minLength: 24)
                versionFooter
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.large)
    }

    private var premiumCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: purchase.isPremium ? "crown.fill" : "sparkles")
                    .foregroundStyle(theme.accent)
                Text(purchase.isPremium ? "Lumen Premium" : "Free plan")
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                if purchase.isPremium {
                    Text("ACTIVE")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(theme.success.opacity(0.18))
                        .foregroundStyle(theme.success)
                        .clipShape(Capsule())
                }
            }
            Text(purchase.isPremium
                 ? "Thanks for supporting Lumen. AI summaries and unlimited tags are unlocked."
                 : "Unlock AI weekly summaries, unlimited tags and richer insights.")
                .font(LumenFont.body)
                .foregroundStyle(theme.textSecondary)

            if !purchase.isPremium {
                PrimaryButton("See plans", kind: .filled) {
                    router.presentPaywall = true
                }
            }
        }
        .padding(18)
        .glass()
    }

    private var settingsList: some View {
        VStack(spacing: 0) {
            settingsRow(systemImage: "paintbrush", title: "Appearance",
                        detail: theme.appearance.label) {
                router.push(.appearance, on: .profile)
            }
            divider
            settingsRow(systemImage: "info.circle", title: "About") {
                router.push(.about, on: .profile)
            }
            if admin.isAdminUnlocked {
                divider
                settingsRow(systemImage: "lock.shield", title: "Admin",
                            detail: admin.environment.label) {
                    router.push(.admin, on: .profile)
                }
            }
        }
        .background(theme.bgElevated)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(theme.separator, lineWidth: 1)
        )
    }

    private var divider: some View {
        Rectangle()
            .fill(theme.separator)
            .frame(height: 1)
            .padding(.leading, 56)
    }

    private func settingsRow(
        systemImage: String,
        title: String,
        detail: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: {
            Haptics.play(.selection)
            action()
        }) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(theme.accentSoft)
                    Image(systemName: systemImage).foregroundStyle(theme.accent)
                }.frame(width: 32, height: 32)

                Text(title)
                    .font(LumenFont.body)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                if let detail {
                    Text(detail)
                        .font(LumenFont.callout)
                        .foregroundStyle(theme.textSecondary)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable(scale: 0.99, haptic: .selection))
    }

    private var versionFooter: some View {
        VStack(spacing: 4) {
            Text("Lumen")
                .font(LumenFont.callout)
                .foregroundStyle(theme.textTertiary)
            Button(action: handleVersionTap) {
                HStack(spacing: 6) {
                    Text("v\(AppInfo.version) (\(AppInfo.build))")
                        .font(LumenFont.caption)
                        .foregroundStyle(theme.textTertiary)
                    if versionTapCount > 0 && versionTapCount < 7 {
                        Text("• \(7 - versionTapCount)")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.accent)
                    }
                }
                .contentShape(Rectangle())
                .padding(8)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("App version")
        }
        .padding(.top, 8)
    }

    private func handleVersionTap() {
        Haptics.play(.selection)
        versionTapCount += 1
        versionResetTask?.cancel()
        versionResetTask = Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            await MainActor.run { versionTapCount = 0 }
        }
        if versionTapCount >= 7 {
            versionTapCount = 0
            admin.isAdminUnlocked = true
            Haptics.play(.success)
            app.showSuccess("Admin unlocked")
            router.push(.admin, on: .profile)
        }
    }
}

enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }
    static var build: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }
}
