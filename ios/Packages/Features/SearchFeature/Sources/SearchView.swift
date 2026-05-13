#if canImport(SwiftUI)
import SwiftUI
import AppCore
import AppServices
import DesignSystem

public struct SearchView: View {
    @State private var model: SearchViewModel
    @Environment(\.dismiss) private var dismiss

    public init(model: SearchViewModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SVTextField(
                    text: Binding(get: { model.query }, set: { model.updateQuery($0) }),
                    placeholder: "Ask your vault…",
                    icon: "magnifyingglass",
                    keyboard: .search,
                    autofocus: true,
                    onSubmit: { Task { await model.runSearch() } }
                )
                .padding(.horizontal, Spacing.lg)
                .padding(.top, Spacing.md)

                content
            }
            .background(Color.svBackground)
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .idle:
            SVEmptyState(
                icon: "sparkles",
                title: "Search by meaning",
                message: "Try \"that miso recipe\" or \"the apartment with the roof deck\""
            )
        case .searching:
            VStack { ProgressView().controlSize(.large) }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .results(let results) where results.isEmpty:
            SVEmptyState(
                icon: "magnifyingglass",
                title: "No matches",
                message: "Try different words, or clear filters."
            )
        case .results(let results):
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(results) { result in
                        Button { model.openResult(result) } label: {
                            SVItemRow(item: result.item, snippet: result.matchedSnippet)
                                .padding(.horizontal, Spacing.lg)
                        }
                        .buttonStyle(.plain)
                        Divider().background(Color.svSeparator)
                    }
                }
                .padding(.top, Spacing.md)
            }
        case .failure(let error):
            SVErrorBanner(error: error, onRetry: { Task { await model.runSearch() } })
                .padding(Spacing.lg)
        }
    }
}

#Preview {
    let env = AppEnvironment.preview(seedItems: VaultItem.previewSet())
    return SearchView(
        model: SearchViewModel(
            userId: "preview-user",
            search: env.search,
            analytics: env.analytics
        )
    )
}
#endif
