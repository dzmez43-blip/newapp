#if canImport(SwiftUI)
import SwiftUI
import AppCore

/// Inline error banner. Maps a DomainError to a presentable message and an
/// optional retry button.
public struct SVErrorBanner: View {
    private let error: DomainError
    private let onRetry: (() -> Void)?
    private let onDismiss: (() -> Void)?

    public init(
        error: DomainError,
        onRetry: (() -> Void)? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        self.error = error
        self.onRetry = onRetry
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .font(.svBodyEmphasis)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(error.errorDescription ?? "Something went wrong")
                    .font(.svFootnote)
                    .foregroundStyle(.svContentPrimary)
                if let onRetry {
                    Button("Try again", action: onRetry)
                        .font(.svCaptionEmphasis)
                        .foregroundStyle(.svBrand)
                }
            }
            Spacer(minLength: 0)
            if let onDismiss {
                Button {
                    Haptics.play(.selection)
                    onDismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.svContentTertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss")
            }
        }
        .padding(Spacing.md)
        .background(tint.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .stroke(tint.opacity(0.3), lineWidth: BorderWidth.hairline)
        )
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
    }

    private var icon: String {
        switch error {
        case .offline:                "wifi.slash"
        case .quotaExceeded:          "lock.fill"
        case .notAuthenticated:       "person.crop.circle.badge.exclamationmark"
        case .notAuthorized:          "lock.shield"
        case .rateLimited:            "hourglass"
        default:                      "exclamationmark.triangle.fill"
        }
    }

    private var tint: Color {
        switch error {
        case .offline, .rateLimited:  .svWarning
        case .quotaExceeded:          .svBrand
        default:                      .svDanger
        }
    }
}

#Preview {
    VStack(spacing: Spacing.md) {
        SVErrorBanner(error: .offline, onRetry: {})
        SVErrorBanner(error: .quotaExceeded(.items), onDismiss: {})
        SVErrorBanner(error: .backend("503"), onRetry: {}, onDismiss: {})
    }
    .padding()
    .background(Color.svBackground)
}
#endif
