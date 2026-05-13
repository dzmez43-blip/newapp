//  OfflineBanner.swift
//  Lumen
//
//  Persistent banner pinned to the top while the network is unreachable.

import SwiftUI

struct OfflineBanner: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var network: NetworkMonitor

    var body: some View {
        if !network.isOnline {
            HStack(spacing: 8) {
                Image(systemName: "wifi.slash")
                    .font(.system(size: 13, weight: .semibold))
                Text("You're offline. Showing cached data.")
                    .font(LumenFont.caption)
                    .lineLimit(1)
            }
            .foregroundStyle(theme.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(theme.warning.opacity(0.18))
            )
            .overlay(
                Capsule().strokeBorder(theme.warning.opacity(0.4), lineWidth: 1)
            )
            .transition(.opacity.combined(with: .move(edge: .top)))
            .accessibilityLabel("Offline mode")
        }
    }
}
