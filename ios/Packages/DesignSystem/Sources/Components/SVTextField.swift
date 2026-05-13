#if canImport(SwiftUI)
import SwiftUI

public struct SVTextField: View {
    @Binding private var text: String
    private let placeholder: String
    private let icon: String?
    private let keyboard: KeyboardKind
    private let autofocus: Bool
    private let onSubmit: (() -> Void)?

    public enum KeyboardKind {
        case `default`
        case email
        case url
        case search
    }

    public init(
        text: Binding<String>,
        placeholder: String,
        icon: String? = nil,
        keyboard: KeyboardKind = .default,
        autofocus: Bool = false,
        onSubmit: (() -> Void)? = nil
    ) {
        self._text = text
        self.placeholder = placeholder
        self.icon = icon
        self.keyboard = keyboard
        self.autofocus = autofocus
        self.onSubmit = onSubmit
    }

    @FocusState private var focused: Bool

    public var body: some View {
        HStack(spacing: Spacing.sm) {
            if let icon {
                Image(systemName: icon).foregroundStyle(.svContentSecondary)
            }
            TextField(placeholder, text: $text)
                .focused($focused)
                .applyKeyboard(keyboard)
                .submitLabel(keyboard == .search ? .search : .return)
                .onSubmit { onSubmit?() }
            if !text.isEmpty {
                Button {
                    text = ""
                    Haptics.play(.selection)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.svContentTertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear")
            }
        }
        .padding(.vertical, Spacing.md)
        .padding(.horizontal, Spacing.lg)
        .background(Color.svSurfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.md)
                .stroke(focused ? Color.svBrand : Color.svSeparator, lineWidth: BorderWidth.regular)
        )
        .onAppear { if autofocus { focused = true } }
    }
}

private extension View {
    @ViewBuilder
    func applyKeyboard(_ kind: SVTextField.KeyboardKind) -> some View {
        switch kind {
        case .default:
            self
                .textInputAutocapitalization(.sentences)
                .autocorrectionDisabled(false)
        case .email:
            self
                .textContentType(.emailAddress)
                #if canImport(UIKit)
                .keyboardType(.emailAddress)
                #endif
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
        case .url:
            self
                .textContentType(.URL)
                #if canImport(UIKit)
                .keyboardType(.URL)
                #endif
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
        case .search:
            self
                #if canImport(UIKit)
                .keyboardType(.webSearch)
                #endif
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
        }
    }
}

#Preview {
    VStack(spacing: Spacing.lg) {
        SVTextField(text: .constant(""), placeholder: "Search your vault", icon: "magnifyingglass", keyboard: .search)
        SVTextField(text: .constant("hello@scrollvault.app"), placeholder: "Email", icon: "envelope", keyboard: .email)
    }
    .padding()
    .background(Color.svBackground)
}
#endif
