#if canImport(SwiftUI)
import SwiftUI

/// Typography ramp. Built on Dynamic Type so it scales for accessibility.
/// Custom fonts are *not* wired up here — the brand uses SF Pro. If we
/// ever ship a custom face, only this file changes.
public extension Font {
    static let svDisplay     = Font.system(.largeTitle, design: .rounded, weight: .bold)
    static let svTitle       = Font.system(.title,      design: .rounded, weight: .bold)
    static let svTitle2      = Font.system(.title2,     design: .rounded, weight: .semibold)
    static let svHeadline    = Font.system(.headline,   design: .rounded, weight: .semibold)
    static let svBody        = Font.system(.body,       design: .default,  weight: .regular)
    static let svBodyEmphasis = Font.system(.body,      design: .default,  weight: .semibold)
    static let svCallout     = Font.system(.callout,    design: .default,  weight: .regular)
    static let svFootnote    = Font.system(.footnote,   design: .default,  weight: .regular)
    static let svCaption     = Font.system(.caption,    design: .default,  weight: .regular)
    static let svCaptionEmphasis = Font.system(.caption, design: .default, weight: .semibold)

    /// For numeric badges, timers — uses tabular, monospaced digits.
    static let svMonoCaption = Font.system(.caption, design: .monospaced, weight: .medium)
}
#endif
