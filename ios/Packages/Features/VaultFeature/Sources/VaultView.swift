#if canImport(SwiftUI)
import SwiftUI
import AppCore
import AppServices
import DesignSystem

public struct VaultView: View {
    @State private var model: VaultViewModel
    @State private var selected: VaultItem?

    /// Hooks the parent provides so the vault doesn't need to know about
    /// the rest of the app.
    public var onCaptureTapped: () -> Void
    public var onSearchTapped: () -> Void

    public init(
        model: VaultViewModel,
        onCaptureTapped: @escaping () -> Void = {},
        onSearchTapped: @escaping () -> Void = {}
    ) {
        _model = State(initialValue: model)
        self.onCaptureTapped = onCaptureTapped
        self.onSearchTapped = onSearchTapped
    }

    public var body: some View {
        NavigationStack {
            content
                .navigationTitle("Vault")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: onCaptureTapped) {
                            Image(systemName: "plus.circle.fill").foregroundStyle(Color.svBrand)
                        }
                        .accessibilityLabel("Capture")
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: onSearchTapped) {
                            Image(systemName: "magnifyingglass").foregroundStyle(Color.svContentPrimary)
                        }
                        .accessibilityLabel("Search")
                    }
                }
                .background(Color.svBackground)
                .scrollContentBackground(.hidden)
        }
        .onAppear { model.onAppear() }
        .onDisappear { model.onDisappear() }
        .sheet(item: $selected) { item in
            ItemDetailView(item: item)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            SVEmptyState(
                icon: "tray",
                title: "Your vault is empty",
                message: "Save anything you scroll past — links, screenshots, voice memos. Search by meaning, not keyword.",
                action: ("Capture your first item", onCaptureTapped)
            )
        case .loaded(let items) where items.isEmpty:
            SVEmptyState(
                icon: "line.3.horizontal.decrease.circle",
                title: "No items match",
                message: "Try clearing the filter."
            )
        case .loaded(let items):
            list(items)
        case .failure(let error):
            VStack {
                SVErrorBanner(error: error)
                    .padding(Spacing.lg)
                Spacer()
            }
        }
    }

    private func list(_ items: [VaultItem]) -> some View {
        List {
            Section {
                FilterRow(filter: $model.filter)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: Spacing.md, leading: Spacing.lg, bottom: Spacing.md, trailing: Spacing.lg))
                    .listRowBackground(Color.svBackground)
            }
            Section {
                ForEach(items) { item in
                    Button { selected = item } label: { SVItemRow(item: item) }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button(role: .destructive) {
                                Task { await model.delete(item) }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                        .listRowBackground(Color.svBackground)
                        .listRowSeparatorTint(Color.svSeparator)
                }
            }
        }
        .listStyle(.plain)
    }
}

private struct FilterRow: View {
    @Binding var filter: ItemFilter

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                SVChip("All", variant: filter.kinds.isEmpty ? .selected : .neutral) {
                    filter.kinds = []
                }
                ForEach(ItemKind.allCases, id: \.self) { kind in
                    let selected = filter.kinds.contains(kind)
                    SVChip(kind.rawValue.capitalized, variant: selected ? .selected : .neutral) {
                        if selected { filter.kinds.remove(kind) } else { filter.kinds.insert(kind) }
                    }
                }
            }
        }
    }
}

private struct ItemDetailView: View {
    let item: VaultItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                Text(item.displayTitle).font(.svTitle)
                if let url = item.sourceURL {
                    Link(destination: url) {
                        Label(url.absoluteString, systemImage: "link")
                            .font(.svFootnote)
                            .foregroundStyle(Color.svBrand)
                    }
                }
                if let note = item.note, !note.isEmpty {
                    Text(note).font(.svBody).foregroundStyle(Color.svContentSecondary)
                }
                if let extracted = item.extractedText, !extracted.isEmpty {
                    SVCard {
                        Text(extracted).font(.svFootnote).foregroundStyle(Color.svContentPrimary)
                    }
                }
            }
            .padding(Spacing.lg)
        }
        .background(Color.svBackground)
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    let env = AppEnvironment.preview(seedItems: VaultItem.previewSet())
    return VaultView(
        model: VaultViewModel(userId: "preview-user", items: env.items, analytics: env.analytics)
    )
}
#endif
