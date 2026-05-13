#if canImport(SwiftUI)
import SwiftUI
import AppCore
import AppServices
import DesignSystem

public struct OnboardingView: View {
    @State private var model: OnboardingViewModel
    public var onComplete: () -> Void

    public init(model: OnboardingViewModel, onComplete: @escaping () -> Void) {
        _model = State(initialValue: model)
        self.onComplete = onComplete
    }

    public var body: some View {
        VStack(spacing: 0) {
            TabView(selection: Binding(
                get: { model.step },
                set: { model.step = $0 }
            )) {
                ForEach(OnboardingStep.allCases) { step in
                    StepView(step: step).tag(step)
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            VStack(spacing: Spacing.md) {
                if let error = model.lastError {
                    SVErrorBanner(error: error, onDismiss: { model.lastError = nil })
                }
                SVButton(
                    model.step == .ready ? "Start using ScrollVault" : "Continue",
                    size: .large,
                    isLoading: model.isWorking
                ) {
                    Task {
                        if await model.advance() { onComplete() }
                    }
                }
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.bottom, Spacing.xxl)
        }
        .background(Color.svBackground)
        .task { model.start() }
    }
}

private struct StepView: View {
    let step: OnboardingStep

    var body: some View {
        VStack(spacing: Spacing.lg) {
            Spacer()
            Image(systemName: step.icon)
                .font(.system(size: 56, weight: .regular))
                .foregroundStyle(Color.svBrand)
            Text(step.title)
                .font(.svDisplay)
                .multilineTextAlignment(.center)
            Text(step.message)
                .font(.svBody)
                .foregroundStyle(.svContentSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.xl)
            Spacer()
        }
        .padding(Spacing.xl)
    }
}

#Preview {
    let env = AppEnvironment.preview()
    return OnboardingView(
        model: OnboardingViewModel(auth: env.auth, analytics: env.analytics),
        onComplete: {}
    )
}
#endif
