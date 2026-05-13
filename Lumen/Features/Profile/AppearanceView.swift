//  AppearanceView.swift
//  Lumen
//
//  Lets the user pick System / Light / Dark. Updates ThemeManager which
//  drives `.preferredColorScheme` on the root.

import SwiftUI

struct AppearanceView: View {
    @EnvironmentObject private var theme: ThemeManager

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(AppAppearance.allCases) { option in
                    Button {
                        Haptics.play(.selection)
                        withAnimation(.easeInOut(duration: 0.2)) {
                            theme.appearance = option
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: icon(for: option))
                                .foregroundStyle(theme.accent)
                                .frame(width: 28)
                            Text(option.label)
                                .font(LumenFont.body)
                                .foregroundStyle(theme.textPrimary)
                            Spacer()
                            if theme.appearance == option {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(theme.accent)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 16)
                        .background(theme.bgElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(
                                    theme.appearance == option ? theme.accent : theme.separator,
                                    lineWidth: theme.appearance == option ? 2 : 1
                                )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.pressable(scale: 0.98, haptic: .selection))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func icon(for option: AppAppearance) -> String {
        switch option {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max"
        case .dark:   return "moon"
        }
    }
}
