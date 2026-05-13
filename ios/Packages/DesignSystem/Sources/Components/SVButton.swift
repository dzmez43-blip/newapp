#if canImport(SwiftUI)
import SwiftUI

public struct SVButton: View {
    public enum Style {
        case primary
        case secondary
        case ghost
        case destructive
    }

    public enum Size {
        case regular
        case large

        var verticalPadding: CGFloat {
            switch self { case .regular: 10; case .large: 14 }
        }
        var horizontalPadding: CGFloat {
            switch self { case .regular: 16; case .large: 20 }
        }
        var font: Font {
            switch self { case .regular: .svBodyEmphasis; case .large: .svHeadline }
        }
    }

    private let title: String
    private let icon: String?
    private let style: Style
    private let size: Size
    private let isLoading: Bool
    private let isEnabled: Bool
    private let action: () -> Void

    public init(
        _ title: String,
        icon: String? = nil,
        style: Style = .primary,
        size: Size = .regular,
        isLoading: Bool = false,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.style = style
        self.size = size
        self.isLoading = isLoading
        self.isEnabled = isEnabled
        self.action = action
    }

    public var body: some View {
        Button {
            Haptics.play(style == .destructive ? .warning : .light)
            action()
        } label: {
            HStack(spacing: Spacing.sm) {
                if isLoading {
                    ProgressView().controlSize(.small).tint(foreground)
                } else if let icon {
                    Image(systemName: icon)
                }
                Text(title)
                    .font(size.font)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, size.verticalPadding)
            .padding(.horizontal, size.horizontalPadding)
            .background(background)
            .foregroundStyle(foreground)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md)
                    .stroke(borderColor, lineWidth: borderWidth)
            )
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .opacity(isEnabled ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled || isLoading)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
    }

    private var background: Color {
        switch style {
        case .primary:     .svBrand
        case .secondary:   .svSurfaceElevated
        case .ghost:       .clear
        case .destructive: .svDanger
        }
    }

    private var foreground: Color {
        switch style {
        case .primary, .destructive: .svBrandOnSurface
        case .secondary, .ghost:     .svContentPrimary
        }
    }

    private var borderColor: Color {
        switch style {
        case .secondary: .svSeparator
        case .ghost:     .clear
        default:         .clear
        }
    }

    private var borderWidth: CGFloat {
        switch style {
        case .secondary: BorderWidth.regular
        default:         0
        }
    }
}

#Preview("Buttons") {
    VStack(spacing: Spacing.lg) {
        SVButton("Continue", action: {})
        SVButton("Continue", style: .secondary, action: {})
        SVButton("Cancel", style: .ghost, action: {})
        SVButton("Delete account", icon: "trash", style: .destructive, action: {})
        SVButton("Loading", isLoading: true, action: {})
        SVButton("Disabled", isEnabled: false, action: {})
    }
    .padding()
    .background(Color.svBackground)
}
#endif
