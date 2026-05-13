//  ErrorState.swift
//  Lumen
//
//  Inline error state with mandatory retry action — used by every async view.

import SwiftUI

struct ErrorState: View {
    @EnvironmentObject private var theme: ThemeManager

    let title: String
    let message: String
    let retry: () -> Void

    init(
        title: String = "Something went wrong",
        message: String,
        retry: @escaping () -> Void
    ) {
        self.title = title
        self.message = message
        self.retry = retry
    }

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 40))
                .foregroundStyle(theme.warning)

            Text(title)
                .font(LumenFont.title)
                .foregroundStyle(theme.textPrimary)

            Text(message)
                .font(LumenFont.body)
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            PrimaryButton("Try again", kind: .tinted, haptic: .medium) {
                retry()
            }
            .frame(maxWidth: 240)
            .padding(.top, 4)
        }
        .padding(.vertical, 32)
        .frame(maxWidth: .infinity)
    }
}

/// Banner shown at the top of a screen for transient errors.
/// Auto-dismisses after `autoDismiss` seconds when set.
struct ErrorBanner: View {
    @EnvironmentObject private var theme: ThemeManager

    let message: String
    @Binding var isVisible: Bool
    var autoDismiss: TimeInterval? = 4.0

    var body: some View {
        if isVisible {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(theme.danger)
                Text(message)
                    .font(LumenFont.callout)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(2)
                Spacer(minLength: 8)
                Button {
                    Haptics.play(.selection)
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        isVisible = false
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(theme.textSecondary)
                        .padding(6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable(scale: 0.92, haptic: .selection))
                .accessibilityLabel("Dismiss error")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .glass(cornerRadius: 14)
            .padding(.horizontal, 16)
            .transition(.move(edge: .top).combined(with: .opacity))
            .task(id: isVisible) {
                guard isVisible, let autoDismiss else { return }
                try? await Task.sleep(nanoseconds: UInt64(autoDismiss * 1_000_000_000))
                if !Task.isCancelled {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        isVisible = false
                    }
                }
            }
            .onAppear { Haptics.play(.error) }
        }
    }
}

/// Success toast — used by paywall and journal save flows.
struct SuccessToast: View {
    @EnvironmentObject private var theme: ThemeManager

    let message: String
    @Binding var isVisible: Bool
    var autoDismiss: TimeInterval = 2.5

    var body: some View {
        if isVisible {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(theme.success)
                Text(message)
                    .font(LumenFont.callout)
                    .foregroundStyle(theme.textPrimary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .glass(cornerRadius: 14)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .task(id: isVisible) {
                guard isVisible else { return }
                try? await Task.sleep(nanoseconds: UInt64(autoDismiss * 1_000_000_000))
                if !Task.isCancelled {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        isVisible = false
                    }
                }
            }
            .onAppear { Haptics.play(.success) }
        }
    }
}
