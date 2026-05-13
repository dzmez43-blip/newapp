#if canImport(SwiftUI)
import SwiftUI
import AppCore
import AppServices
import DesignSystem

public struct CaptureView: View {
    @State private var model: CaptureViewModel
    @Environment(\.dismiss) private var dismiss

    public init(model: CaptureViewModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    modeRow
                    inputForm
                    if let error = model.lastError {
                        SVErrorBanner(error: error, onDismiss: { model.lastError = nil })
                    }
                    SVButton(
                        "Save to vault",
                        icon: "tray.and.arrow.down",
                        size: .large,
                        isLoading: model.isSaving,
                        isEnabled: model.canSave,
                        action: {
                            Task {
                                if await model.save() { dismiss() }
                            }
                        }
                    )
                }
                .padding(Spacing.lg)
            }
            .navigationTitle("Capture")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.svBackground)
            .scrollContentBackground(.hidden)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var modeRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(CaptureViewModel.Mode.allCases, id: \.self) { mode in
                    SVChip(
                        mode.title,
                        icon: mode.icon,
                        variant: model.mode == mode ? .selected : .neutral,
                        onTap: { model.mode = mode }
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var inputForm: some View {
        switch model.mode {
        case .url:
            VStack(alignment: .leading, spacing: Spacing.sm) {
                SVTextField(
                    text: $model.urlText,
                    placeholder: "https://...",
                    icon: "link",
                    keyboard: .url,
                    autofocus: true
                )
                noteField
            }
        case .text:
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("Text").font(.svCaptionEmphasis).foregroundStyle(.svContentSecondary)
                TextEditor(text: $model.bodyText)
                    .frame(minHeight: 160)
                    .padding(Spacing.sm)
                    .background(Color.svSurfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                noteField
            }
        case .image:
            SVCard {
                Text("Image picker coming in M1. The pipeline (OCR + index) is ready.")
                    .font(.svFootnote)
                    .foregroundStyle(.svContentSecondary)
            }
        case .voice:
            SVCard {
                Text("Voice recorder coming in M1. The pipeline (ASR + index) is ready.")
                    .font(.svFootnote)
                    .foregroundStyle(.svContentSecondary)
            }
        }
    }

    private var noteField: some View {
        SVTextField(
            text: $model.note,
            placeholder: "Add a note (optional)",
            icon: "text.alignleft"
        )
    }
}

#Preview {
    let env = AppEnvironment.preview()
    return CaptureView(
        model: CaptureViewModel(userId: "preview-user", capture: env.capture, analytics: env.analytics)
    )
}
#endif
