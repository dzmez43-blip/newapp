//  AboutView.swift
//  Lumen

import SwiftUI

struct AboutView: View {
    @EnvironmentObject private var theme: ThemeManager

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(theme.accentSoft)
                    Image(systemName: "sparkles")
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(theme.accent)
                }
                .frame(width: 96, height: 96)

                Text("Lumen")
                    .font(LumenFont.largeTitle)
                    .foregroundStyle(theme.textPrimary)
                Text("Version \(AppInfo.version) (\(AppInfo.build))")
                    .font(LumenFont.callout)
                    .foregroundStyle(theme.textSecondary)

                Text("A simple journaling and insights app, built carefully.")
                    .font(LumenFont.body)
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.top, 32)
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}
