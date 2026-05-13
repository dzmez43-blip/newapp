#if canImport(SwiftUI)
import SwiftUI

/// Semantic color tokens. Views must use these (or asset-catalog colors via
/// `Color("token")`), never raw RGB. This is the only place where light/dark
/// mode mapping is decided.
public extension Color {
    // MARK: surfaces

    static let svBackground = Color(
        light: Color(red: 0.99, green: 0.99, blue: 0.99),
        dark:  Color(red: 0.04, green: 0.04, blue: 0.06)
    )

    static let svSurface = Color(
        light: .white,
        dark: Color(red: 0.10, green: 0.10, blue: 0.13)
    )

    static let svSurfaceElevated = Color(
        light: .white,
        dark: Color(red: 0.14, green: 0.14, blue: 0.18)
    )

    static let svSeparator = Color(
        light: Color(red: 0.91, green: 0.91, blue: 0.93),
        dark:  Color(red: 0.20, green: 0.20, blue: 0.24)
    )

    // MARK: content

    static let svContentPrimary = Color(
        light: Color(red: 0.06, green: 0.06, blue: 0.10),
        dark:  Color(red: 0.96, green: 0.96, blue: 0.98)
    )

    static let svContentSecondary = Color(
        light: Color(red: 0.36, green: 0.36, blue: 0.42),
        dark:  Color(red: 0.66, green: 0.66, blue: 0.72)
    )

    static let svContentTertiary = Color(
        light: Color(red: 0.56, green: 0.56, blue: 0.62),
        dark:  Color(red: 0.46, green: 0.46, blue: 0.52)
    )

    // MARK: brand

    /// Primary action color. Indigo with a violet shift.
    static let svBrand = Color(
        light: Color(red: 0.32, green: 0.27, blue: 0.90),
        dark:  Color(red: 0.45, green: 0.40, blue: 1.00)
    )

    static let svBrandOnSurface = Color.white

    // MARK: status

    static let svSuccess = Color(
        light: Color(red: 0.10, green: 0.65, blue: 0.40),
        dark:  Color(red: 0.30, green: 0.78, blue: 0.55)
    )

    static let svWarning = Color(
        light: Color(red: 0.85, green: 0.55, blue: 0.10),
        dark:  Color(red: 1.00, green: 0.72, blue: 0.30)
    )

    static let svDanger = Color(
        light: Color(red: 0.86, green: 0.20, blue: 0.30),
        dark:  Color(red: 1.00, green: 0.40, blue: 0.50)
    )
}

/// Helper that builds a single Color from light + dark variants without
/// requiring an asset catalog. Falls back to `light` outside iOS/macOS
/// where `UIColor`/`NSColor` aren't available.
public extension Color {
    init(light: Color, dark: Color) {
        #if canImport(UIKit)
        self = Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(dark)
                : UIColor(light)
        })
        #elseif canImport(AppKit)
        self = Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .vibrantDark]) != nil
            return isDark ? NSColor(dark) : NSColor(light)
        })
        #else
        self = light
        #endif
    }
}

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif
#endif
