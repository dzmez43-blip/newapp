#if canImport(SwiftUI)
import SwiftUI
import AppCore
import AppServices
import DesignSystem

public struct PaywallView: View {
    @State private var model: PaywallViewModel
    @Environment(\.dismiss) private var dismiss

    public init(model: PaywallViewModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.xl) {
                    hero
                    benefits
                    offeringList
                    if let error = model.lastError {
                        SVErrorBanner(error: error, onDismiss: { model.lastError = nil })
                    }
                    SVButton(
                        "Continue",
                        size: .large,
                        isLoading: model.isPurchasing,
                        isEnabled: model.selectedOffering != nil
                    ) {
                        Task {
                            if await model.purchaseSelected() { dismiss() }
                        }
                    }
                    SVButton("Restore purchases", style: .ghost) {
                        Task { await model.restore() }
                    }
                    .padding(.bottom, Spacing.xl)
                }
                .padding(Spacing.lg)
            }
            .background(Color.svBackground)
            .scrollContentBackground(.hidden)
            .navigationTitle("ScrollVault Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.svContentTertiary)
                    }
                    .accessibilityLabel("Close")
                }
            }
        }
        .task { await model.load() }
    }

    private var hero: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "sparkles")
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(Color.svBrand)
            Text("Find anything you saved")
                .font(.svDisplay)
                .multilineTextAlignment(.center)
            Text("Unlimited vault, cloud sync, voice capture, and richer cloud search.")
                .font(.svBody)
                .foregroundStyle(.svContentSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            benefit("infinity",      "Unlimited items")
            benefit("icloud",        "Sync across devices")
            benefit("waveform",      "Voice capture")
            benefit("magnifyingglass.circle", "Better cloud search")
            benefit("lock.shield",   "End-to-end encrypted backups")
        }
    }

    private func benefit(_ icon: String, _ title: String) -> some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: icon)
                .font(.svBodyEmphasis)
                .foregroundStyle(Color.svBrand)
                .frame(width: 24)
            Text(title).font(.svBody)
            Spacer()
        }
    }

    private var offeringList: some View {
        VStack(spacing: Spacing.md) {
            ForEach(model.offerings) { offering in
                OfferingRow(
                    offering: offering,
                    isSelected: model.selectedOffering?.id == offering.id,
                    onTap: { model.selectedOffering = offering }
                )
            }
        }
    }
}

private struct OfferingRow: View {
    let offering: SubscriptionOffering
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button {
            Haptics.play(.selection)
            onTap()
        } label: {
            HStack(spacing: Spacing.lg) {
                ZStack {
                    Circle().stroke(isSelected ? Color.svBrand : Color.svSeparator, lineWidth: BorderWidth.bold)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle().fill(Color.svBrand).frame(width: 12, height: 12)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(offering.displayName).font(.svBodyEmphasis).foregroundStyle(.svContentPrimary)
                    if let note = offering.pricePerPeriodNote {
                        Text(note).font(.svFootnote).foregroundStyle(.svContentSecondary)
                    }
                }
                Spacer()
                Text(offering.localizedPrice).font(.svHeadline).foregroundStyle(.svContentPrimary)
            }
            .padding(Spacing.lg)
            .background(Color.svSurface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md)
                    .stroke(isSelected ? Color.svBrand : Color.svSeparator, lineWidth: isSelected ? BorderWidth.bold : BorderWidth.hairline)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    let env = AppEnvironment.preview()
    return PaywallView(
        model: PaywallViewModel(
            placement: .onboarding,
            subscriptions: env.subscriptions,
            analytics: env.analytics
        )
    )
}
#endif
