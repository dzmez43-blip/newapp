//  ThemeManager.swift
//  Lumen
//
//  Single source of truth for color, material, and color-scheme.
//  Feature code MUST NOT use Color.black / Color.white / hardcoded hex.

import SwiftUI
import Combine

/// User-selectable appearance.
enum AppAppearance: String, CaseIterable, Identifiable, Codable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

@MainActor
final class ThemeManager: ObservableObject {
    @AppStorage("lumen.appearance") private var storedAppearance: String = AppAppearance.system.rawValue

    @Published var appearance: AppAppearance = .system {
        didSet { storedAppearance = appearance.rawValue }
    }

    init() {
        self.appearance = AppAppearance(rawValue: storedAppearance) ?? .system
    }

    // MARK: - Semantic palette
    // All views read colors from here. Dark/light variants are defined in
    // Assets-free `Color(light:dark:)` helpers below so the project compiles
    // without an .xcassets bundle.

    let accent       = Color(light: .hex(0x6E56CF), dark: .hex(0x9E8CFC))
    let accentSoft   = Color(light: .hex(0xEDE9FE), dark: .hex(0x2A2440))

    let bg           = Color(light: .hex(0xF7F7FB), dark: .hex(0x0B0B10))
    let bgElevated   = Color(light: .hex(0xFFFFFF), dark: .hex(0x15151D))
    let bgInset      = Color(light: .hex(0xF1F1F6), dark: .hex(0x1B1B25))

    let textPrimary   = Color(light: .hex(0x0E0E12), dark: .hex(0xF5F5F7))
    let textSecondary = Color(light: .hex(0x53535C), dark: .hex(0xAFAFB8))
    let textTertiary  = Color(light: .hex(0x8A8A92), dark: .hex(0x6F6F78))

    let separator    = Color(light: .hex(0xE5E5EC), dark: .hex(0x26262F))
    let success      = Color(light: .hex(0x16A34A), dark: .hex(0x4ADE80))
    let warning      = Color(light: .hex(0xD97706), dark: .hex(0xFBBF24))
    let danger       = Color(light: .hex(0xDC2626), dark: .hex(0xF87171))

    // Tab bar surfaces — adapt to theme automatically.
    let tabBarBG     = Color(light: .hex(0xFFFFFF, alpha: 0.78), dark: .hex(0x15151D, alpha: 0.78))
    let tabBarStroke = Color(light: .hex(0x000000, alpha: 0.06), dark: .hex(0xFFFFFF, alpha: 0.08))
}

// MARK: - Color helpers (no asset catalog required)

extension Color {
    /// Convenience initializer for trait-aware colors.
    init(light: Color, dark: Color) {
        #if canImport(UIKit)
        self = Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(dark)
                : UIColor(light)
        })
        #else
        self = light
        #endif
    }

    /// Hex helper used only inside Theme. Feature code must not call this directly.
    static func hex(_ value: UInt32, alpha: Double = 1.0) -> Color {
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8)  & 0xFF) / 255.0
        let b = Double( value        & 0xFF) / 255.0
        return Color(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
