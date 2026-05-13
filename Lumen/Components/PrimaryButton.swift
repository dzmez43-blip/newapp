//  PrimaryButton.swift
//  Lumen
//
//  THE button. Owns:
//   - action
//   - pressed scale (0.96)
//   - haptic feedback
//   - disabled state styling
//   - loading state (async work + spinner, button is non-tappable while loading)

import SwiftUI

enum PrimaryButtonKind {
    case filled
    case tinted
    case ghost
    case destructive
}

struct PrimaryButton<Label: View>: View {
    @EnvironmentObject private var theme: ThemeManager

    let kind: PrimaryButtonKind
    let isLoading: Bool
    let isEnabled: Bool
    let haptic: HapticStyle
    let action: () -> Void
    let label: () -> Label

    init(
        kind: PrimaryButtonKind = .filled,
        isLoading: Bool = false,
        isEnabled: Bool = true,
        haptic: HapticStyle = .medium,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.kind = kind
        self.isLoading = isLoading
        self.isEnabled = isEnabled
        self.haptic = haptic
        self.action = action
        self.label = label
    }

    @State private var isPressed: Bool = false

    var body: some View {
        Button {
            guard isEnabled, !isLoading else { return }
            Haptics.play(haptic)
            action()
        } label: {
            ZStack {
                // Hidden label preserves intrinsic size while spinner is shown.
                label()
                    .opacity(isLoading ? 0 : 1)

                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(foreground)
                }
            }
            .font(LumenFont.headline)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 18)
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(isEnabled ? 1.0 : 0.5)
            .scaleEffect((isPressed && isEnabled && !isLoading) ? 0.96 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: isPressed)
            .animation(.easeInOut(duration: 0.15), value: isLoading)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled || isLoading)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(accessibilityLabel)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in if !isPressed { isPressed = true } }
                .onEnded   { _ in isPressed = false }
        )
    }

    // MARK: - Style resolution

    private var background: some View {
        Group {
            switch kind {
            case .filled:
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.accent)
            case .tinted:
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.accentSoft)
            case .ghost:
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.clear)
            case .destructive:
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.danger)
            }
        }
    }

    private var foreground: Color {
        switch kind {
        case .filled, .destructive: return theme.bgElevated // adapts: white-ish in light, near-black in dark? Actually inverse: keep high contrast
        case .tinted:               return theme.accent
        case .ghost:                return theme.textPrimary
        }
    }

    private var border: Color {
        switch kind {
        case .ghost: return theme.separator
        default:     return .clear
        }
    }

    private var accessibilityLabel: Text {
        if isLoading { return Text("Loading") }
        return Text("")
    }
}

// MARK: - Convenience initializer for a string title

extension PrimaryButton where Label == Text {
    init(
        _ title: String,
        kind: PrimaryButtonKind = .filled,
        isLoading: Bool = false,
        isEnabled: Bool = true,
        haptic: HapticStyle = .medium,
        action: @escaping () -> Void
    ) {
        self.init(
            kind: kind,
            isLoading: isLoading,
            isEnabled: isEnabled,
            haptic: haptic,
            action: action
        ) {
            Text(title)
        }
    }
}
