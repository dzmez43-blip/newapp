#if canImport(SwiftUI)
import SwiftUI
import AppCore

/// One row in the vault list. Renders a `VaultItem` with its kind icon,
/// title, source, and a snippet. Tappable through the parent's row action.
public struct SVItemRow: View {
    private let item: VaultItem
    private let snippet: String?

    public init(item: VaultItem, snippet: String? = nil) {
        self.item = item
        self.snippet = snippet
    }

    public var body: some View {
        HStack(alignment: .top, spacing: Spacing.lg) {
            iconBadge
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(item.displayTitle)
                    .font(.svBodyEmphasis)
                    .foregroundStyle(.svContentPrimary)
                    .lineLimit(2)
                if let snippet, !snippet.isEmpty {
                    Text(snippet)
                        .font(.svFootnote)
                        .foregroundStyle(.svContentSecondary)
                        .lineLimit(2)
                }
                HStack(spacing: Spacing.sm) {
                    SVChip(item.source.rawValue.capitalized, icon: sourceIcon, variant: .info)
                    if item.processing != .ready {
                        SVChip(item.processing.rawValue.capitalized, variant: .neutral)
                    }
                    Spacer()
                    Text(relativeDate)
                        .font(.svCaption)
                        .foregroundStyle(.svContentTertiary)
                }
                .padding(.top, Spacing.xs)
            }
        }
        .padding(.vertical, Spacing.md)
        .accessibilityElement(children: .combine)
    }

    private var iconBadge: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Radius.md)
                .fill(Color.svSurfaceElevated)
                .frame(width: 44, height: 44)
            Image(systemName: kindIcon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.svBrand)
        }
    }

    private var kindIcon: String {
        switch item.kind {
        case .link:  "link"
        case .image: "photo"
        case .video: "play.rectangle"
        case .text:  "text.alignleft"
        case .audio: "waveform"
        }
    }

    private var sourceIcon: String {
        switch item.source {
        case .tiktok:     "music.note"
        case .instagram:  "camera"
        case .twitter:    "bubble.left"
        case .youtube:    "play.rectangle.fill"
        case .reddit:     "person.3"
        case .web:        "globe"
        case .manual:     "square.and.pencil"
        case .shareSheet: "square.and.arrow.up"
        case .voice:      "mic"
        }
    }

    private var relativeDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: item.createdAt, relativeTo: Date())
    }
}

#Preview {
    VStack {
        SVItemRow(item: VaultItem.previewSet().first!, snippet: "Whisk miso, mirin, sake. Glaze salmon. Broil 8 min.")
            .padding(.horizontal, Spacing.lg)
        Divider().background(Color.svSeparator)
        SVItemRow(item: VaultItem.previewSet().last!)
            .padding(.horizontal, Spacing.lg)
    }
    .background(Color.svBackground)
}
#endif
