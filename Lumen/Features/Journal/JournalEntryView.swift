//  JournalEntryView.swift
//  Lumen
//
//  Detail screen for a single entry. Has its own loading / error / not-found states.

import SwiftUI

struct JournalEntryView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var journal: JournalService
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var app: AppState

    let entryId: UUID

    @State private var state: Loadable<JournalEntry> = .idle
    @State private var deleting = false
    @State private var loadTask: Task<Void, Never>?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AsyncContent(
                    state: state,
                    onRetry: { reload() },
                    emptyTitle: "Entry not found",
                    emptyMessage: "This entry has been deleted or moved.",
                    emptyImage: "questionmark.folder"
                ) { entry in
                    detail(entry)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle("Entry")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let entry = state.value {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            Haptics.play(.selection)
                            router.push(.composeEntry(entry.id), on: .journal)
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            Task { await delete(entry.id) }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(theme.accent)
                            .padding(6)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Entry actions")
                }
            }
        }
        .task(id: entryId) { reload() }
        .onDisappear { loadTask?.cancel() }
    }

    @ViewBuilder
    private func detail(_ entry: JournalEntry) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: entry.mood.symbol)
                    .foregroundStyle(theme.accent)
                Text(entry.mood.label)
                    .font(LumenFont.callout)
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Text(entry.updatedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(LumenFont.caption)
                    .foregroundStyle(theme.textTertiary)
            }

            if let url = entry.coverImageURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        Skeleton(cornerRadius: 16).frame(height: 200)
                    case .success(let image):
                        image.resizable().scaledToFill().frame(height: 200).clipped()
                    case .failure:
                        EmptyView()
                    @unknown default:
                        EmptyView()
                    }
                }
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            Text(entry.title.isEmpty ? "Untitled" : entry.title)
                .font(LumenFont.largeTitle)
                .foregroundStyle(theme.textPrimary)

            Text(entry.body.isEmpty ? "No content yet." : entry.body)
                .font(LumenFont.body)
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            if !entry.tags.isEmpty {
                tagFlow(entry.tags)
            }

            PrimaryButton(
                "Delete entry",
                kind: .destructive,
                isLoading: deleting,
                haptic: .warning
            ) {
                Task { await delete(entry.id) }
            }
            .padding(.top, 12)
        }
    }

    private func tagFlow(_ tags: [String]) -> some View {
        HStack(spacing: 8) {
            ForEach(tags, id: \.self) { tag in
                Text("#\(tag)")
                    .font(LumenFont.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(theme.accentSoft)
                    .foregroundStyle(theme.accent)
                    .clipShape(Capsule())
            }
        }
    }

    // MARK: - Actions

    private func reload() {
        loadTask?.cancel()
        state = .loading
        loadTask = Task {
            do {
                let all = try await journal.fetchAll()
                if Task.isCancelled { return }
                if let found = all.first(where: { $0.id == entryId }) {
                    state = .loaded(found)
                } else {
                    state = .empty
                }
            } catch {
                if Task.isCancelled { return }
                state = .failed(error)
            }
        }
    }

    private func delete(_ id: UUID) async {
        deleting = true
        defer { deleting = false }
        do {
            try await journal.delete(id)
            app.showSuccess("Entry deleted")
            // Pop back if we're top of the journal stack.
            router.popToRoot(.journal)
        } catch {
            app.showError("Couldn't delete entry. Please try again.")
        }
    }
}
