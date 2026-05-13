#if canImport(SwiftUI)
import SwiftUI

/// A surface card with the standard radius, padding, and shadow. Used as
/// the base for vault list cells, paywall offerings, etc.
public struct SVCard<Content: View>: View {
    private let padding: CGFloat
    private let content: Content

    public init(padding: CGFloat = Spacing.lg, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    public var body: some View {
        content
            .padding(padding)
            .background(Color.svSurface)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md)
                    .stroke(Color.svSeparator, lineWidth: BorderWidth.hairline)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
    }
}

#Preview {
    VStack(spacing: Spacing.lg) {
        SVCard {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Miso glazed salmon").font(.svHeadline)
                Text("Saved from tiktok.com").font(.svFootnote).foregroundStyle(.svContentSecondary)
            }
        }
    }
    .padding()
    .background(Color.svBackground)
}
#endif
