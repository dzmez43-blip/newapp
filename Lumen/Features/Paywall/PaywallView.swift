//  PaywallView.swift
//  Lumen
//
//  Full-screen sheet. Wins:
//   - Plan toggle (radio cards) with haptic + pressed scale
//   - CTA -> purchase flow with loading state on the button
//   - Inline ErrorBanner with auto-dismiss on failure
//   - Full success view after purchase
//   - Restore + Terms / Privacy footer
//   - Persistent dismiss button (X) always visible

import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var purchase: MockPurchaseService
    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss

    @StateObject private var vm = PaywallViewModel()

    var body: some View {
        ZStack(alignment: .top) {
            theme.bg.ignoresSafeArea()

            content

            // Always-visible dismiss button.
            HStack {
                Spacer()
                Button {
                    Haptics.play(.selection)
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.textSecondary)
                        .padding(10)
                        .background(theme.bgElevated)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(theme.separator, lineWidth: 1))
                }
                .buttonStyle(.pressable(scale: 0.92, haptic: .selection))
                .accessibilityLabel("Close paywall")
            }
            .padding(.top, 12)
            .padding(.trailing, 16)

            // Inline error banner with auto-dismiss.
            if vm.errorVisible, let msg = vm.errorMessage {
                VStack {
                    ErrorBanner(message: msg, isVisible: $vm.errorVisible)
                        .padding(.top, 56)
                    Spacer()
                }
            }
        }
        .task {
            vm.bind(purchase)
            vm.load()
        }
        .onDisappear { vm.cancel() }
        .interactiveDismissDisabled(vm.stage == .purchasing || vm.stage == .restoring)
    }

    @ViewBuilder
    private var content: some View {
        switch vm.stage {
        case .browsing, .purchasing, .restoring:
            ScrollView {
                VStack(spacing: 22) {
                    header
                    benefits
                    plans
                    cta
                    Text(legalCopy)
                        .font(LumenFont.caption)
                        .foregroundStyle(theme.textTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                .padding(.horizontal, 20)
                .padding(.top, 64)
                .padding(.bottom, 40)
            }
        case .success:
            successView
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().fill(theme.accentSoft).frame(width: 64, height: 64)
                Image(systemName: "sparkles")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(theme.accent)
            }
            Text("Lumen Premium")
                .font(LumenFont.largeTitle)
                .foregroundStyle(theme.textPrimary)
            Text("AI weekly reflections, unlimited tags, and richer insights — all yours.")
                .font(LumenFont.body)
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
        }
        .padding(.top, 16)
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 12) {
            benefit("brain.head.profile", "AI weekly summaries", "A reflection of your week, automatically.")
            benefit("tag.fill",            "Unlimited tags",       "Organise without limits.")
            benefit("chart.bar.xaxis",      "Richer insights",      "Trends across months, not just days.")
            benefit("icloud.fill",          "iCloud sync",          "Your journal, on every device.")
        }
        .padding(16)
        .glass()
    }

    private func benefit(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.accentSoft)
                Image(systemName: icon).foregroundStyle(theme.accent)
            }
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(LumenFont.headline)
                    .foregroundStyle(theme.textPrimary)
                Text(subtitle)
                    .font(LumenFont.caption)
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer()
        }
    }

    private var plans: some View {
        AsyncContent(
            state: vm.plansState,
            onRetry: { vm.load() },
            emptyTitle: "Plans unavailable",
            emptyMessage: "We couldn't load any plans right now.",
            emptyImage: "tag"
        ) { plans in
            VStack(spacing: 10) {
                ForEach(plans) { plan in
                    planRow(plan)
                }
            }
        }
    }

    private func planRow(_ plan: LumenPlan) -> some View {
        let isSelected = vm.selectedPlanID == plan.id
        return Button {
            vm.select(plan)
        } label: {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    Circle()
                        .strokeBorder(isSelected ? theme.accent : theme.separator, lineWidth: 2)
                    if isSelected {
                        Circle().fill(theme.accent).frame(width: 12, height: 12)
                    }
                }
                .frame(width: 22, height: 22)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(plan.title)
                            .font(LumenFont.headline)
                            .foregroundStyle(theme.textPrimary)
                        if let badge = plan.badge {
                            Text(badge)
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(theme.accent)
                                .foregroundStyle(theme.bgElevated)
                                .clipShape(Capsule())
                        }
                    }
                    Text(plan.priceLabel)
                        .font(LumenFont.callout)
                        .foregroundStyle(theme.textSecondary)
                    if let trial = plan.trialLabel {
                        Text(trial)
                            .font(LumenFont.caption)
                            .foregroundStyle(theme.success)
                    }
                }
                Spacer()
            }
            .padding(14)
            .background(theme.bgElevated)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? theme.accent : theme.separator,
                                  lineWidth: isSelected ? 2 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.pressable(scale: 0.98, haptic: .selection))
        .accessibilityLabel("\(plan.title), \(plan.priceLabel)")
    }

    private var cta: some View {
        VStack(spacing: 10) {
            PrimaryButton(
                ctaTitle,
                kind: .filled,
                isLoading: vm.stage == .purchasing,
                isEnabled: vm.selectedPlan() != nil && vm.stage == .browsing,
                haptic: .medium
            ) {
                Task { await vm.purchase() }
            }

            PrimaryButton(
                "Restore purchases",
                kind: .ghost,
                isLoading: vm.stage == .restoring,
                isEnabled: vm.stage == .browsing,
                haptic: .selection
            ) {
                Task { await vm.restore() }
            }
        }
    }

    private var ctaTitle: String {
        guard let plan = vm.selectedPlan() else { return "Continue" }
        if plan.trialLabel != nil { return "Start free trial" }
        return "Get \(plan.title)"
    }

    private var legalCopy: String {
        "By subscribing, you agree to the Terms and acknowledge the Privacy Policy. Subscriptions auto-renew until cancelled."
    }

    // MARK: - Success view

    private var successView: some View {
        VStack(spacing: 20) {
            Spacer()
            ZStack {
                Circle().fill(theme.success.opacity(0.18)).frame(width: 96, height: 96)
                Image(systemName: "checkmark")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(theme.success)
            }
            Text("You're in")
                .font(LumenFont.largeTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Lumen Premium is unlocked. Your AI summaries will start showing up after your next entries.")
                .font(LumenFont.body)
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            PrimaryButton("Get started", kind: .filled, haptic: .success) {
                dismiss()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 64)
        .onAppear { Haptics.play(.success) }
    }
}
