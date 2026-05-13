//  JournalListView.swift
//  Lumen
//
//  Searchable, paginated-feel list using LazyVStack. NavigationLink uses
//  Route values so destinations are centralised.

import SwiftUI

struct JournalListView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var journal: JournalService
    @EnvironmentObject private var router: Router

    @StateObject private var vm = JournalListViewModel()
    @StateObject private var search = DebouncedText()

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                AsyncContent(
                    state: vm.state,
                    onRetry: { vm.load(query: search.debounced) },
                    emptyTitle: search.debounced.isEmpty ? "No entries yet" : "No matches",
                    emptyMessage: search.debounced.isEmpty
                        ? "Tap the + to write your first entry."
                        : "We couldn't find anything for \"\(search.debounced)\".",
                    emptyImage: search.debounced.isEmpty ? "book" : "magnifyingglass",
                    emptyAction: search.debounced.isEmpty
                        ? ("New entry", { router.push(.composeEntry(nil), on: .journal) })
                        : nil
                ) { entries in
                    ForEach(entries) { entry in
                        NavigationLink(value: Route.journalEntry(entry.id)) {
                            JournalRow(entry: entry)
                        }
                        .buttonStyle(.pressable(scale: 0.98, haptic: .selection))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(theme.bg.ignoresSafeArea())
        .searchable(text: $search.text, prompt: "Search entries")
        .navigationTitle("Journal")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Haptics.play(.medium)
                    router.push(.composeEntry(nil), on: .journal)
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(theme.accent)
                        .padding(8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressable(scale: 0.92, haptic: .medium))
                .accessibilityLabel("New entry")
            }
        }
        .task {
            vm.bind(journal, search: search)
            vm.load()
        }
        .onDisappear { vm.cancel() }      // performance: cancel
        .refreshable { vm.load(query: search.debounced) }
    }
}
