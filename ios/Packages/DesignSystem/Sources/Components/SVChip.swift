#if canImport(SwiftUI)
import SwiftUI

/// A pill / tag. Used for filters, item tags, and source badges.
public struct SVChip: View {
    public enum Variant {
        case neutral
        case selected
        case info
    }

    private let title: String
    private let icon: String?
    private let variant: Variant
    private let onTap: (() -> Void)?

    public init(
        _ title: String,
        icon: String? = nil,
        variant: Variant = .neutral,
        onTap: (() -> Void)? = nil
    ) {
        self.title = title
        self.icon = icon
        self.variant = variant
        self.onTap = onTap
    }

    public var body: some View {
        let body = HStack(spacing: Spacing.xs) {
            if let icon {
                Image(systemName: icon).font(.svCaptionEmphasis)
            }
            Text(title).font(.svCaptionEmphasis)
        }
        .padding(.vertical, Spacing.xs)
        .padding(.horizontal, Spacing.md)
        .background(background)
        .foregroundStyle(foreground)
        .clipShape(Capsule())

        if let onTap {
            Button {
                Haptics.play(.selection)
                onTap()
            } label: { body }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isButton)
        } else {
            body.accessibilityLabel(title)
        }
    }

    private var background: Color {
        switch variant {
        case .neutral:  .svSurfaceElevated
        case .selected: .svBrand
        case .info:     .svBrand.opacity(0.12)
        }
    }

    private var foreground: Color {
        switch variant {
        case .neutral:  .svContentPrimary
        case .selected: .svBrandOnSurface
        case .info:     .svBrand
        }
    }
}

#Preview("Chips") {
    HStack {
        SVChip("All")
        SVChip("Recipes", variant: .selected)
        SVChip("TikTok", icon: "play.rectangle.fill", variant: .info)
    }
    .padding()
    .background(Color.svBackground)
}
#endif
