//  EmptyState.swift
//  Lumen
//
//  Reusable empty-state component for any list/feed.

import SwiftUI

struct EmptyState: View {
    @EnvironmentObject private var theme: ThemeManager

    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(theme.textTertiary)
                .padding(.bottom, 4)

            Text(title)
                .font(LumenFont.title)
                .foregroundStyle(theme.textPrimary)
                .multilineTextAlignment(.center)

            Text(message)
                .font(LumenFont.body)
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            if let actionTitle, let action {
                PrimaryButton(actionTitle, kind: .tinted, action: action)
                    .frame(maxWidth: 240)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
    }
}
