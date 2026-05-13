#if canImport(SwiftUI)
import SwiftUI

public struct SVEmptyState: View {
    private let icon: String
    private let title: String
    private let message: String
    private let action: (title: String, handler: () -> Void)?

    public init(
        icon: String,
        title: String,
        message: String,
        action: (title: String, handler: () -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.action = action
    }

    public var body: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 44, weight: .regular))
                .foregroundStyle(.svContentTertiary)
                .padding(.bottom, Spacing.xs)
            Text(title)
                .font(.svTitle2)
                .multilineTextAlignment(.center)
                .foregroundStyle(.svContentPrimary)
            Text(message)
                .font(.svBody)
                .multilineTextAlignment(.center)
                .foregroundStyle(.svContentSecondary)
                .padding(.horizontal, Spacing.xl)
            if let action {
                SVButton(action.title, action: action.handler)
                    .padding(.top, Spacing.md)
                    .padding(.horizontal, Spacing.xxxl)
            }
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    SVEmptyState(
        icon: "tray",
        title: "Your vault is empty",
        message: "Save anything you scroll past — links, screenshots, voice memos. Search by meaning, not keyword.",
        action: ("Capture your first item", {})
    )
    .background(Color.svBackground)
}
#endif
