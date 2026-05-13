//  Glass.swift
//  Lumen
//
//  Glassmorphism surface that works in both color schemes.

import SwiftUI

struct GlassBackground: ViewModifier {
    @EnvironmentObject private var theme: ThemeManager
    var cornerRadius: CGFloat = 20
    var strokeOpacity: Double = 0.18

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    // Base material — automatically adapts to color scheme.
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    // Subtle tint so the glass remains visible on both themes.
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(theme.bgElevated.opacity(0.35))
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(theme.tabBarStroke, lineWidth: 1)
                    .opacity(strokeOpacity * 5) // already alpha-baked, scale visually
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

extension View {
    func glass(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassBackground(cornerRadius: cornerRadius))
    }
}
