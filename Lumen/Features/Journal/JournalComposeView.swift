//  JournalComposeView.swift
//  Lumen
//
//  New / edit entry. Save button has loading state and is disabled while
//  the title is empty.

import SwiftUI

struct JournalComposeView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var journal: JournalService
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var app: AppState

    let editingId: UUID?

    @State private var entry: JournalEntry = .draft()
    @State private var loadState: Loadable<JournalEntry> = .idle
    @State private var saving = false
    @State private var newTag = ""
    @FocusState private var bodyFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                AsyncContent(
                    state: loadState,
                    onRetry: { loadIfNeeded() },
                    emptyTitle: "Entry not found",
                    emptyMessage: "We couldn't find that entry to edit.",
                    emptyImage: "questionmark.folder"
                ) { _ in
                    composer
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 80)
        }
        .background(theme.bg.ignoresSafeArea())
        .navigationTitle(editingId == nil ? "New entry" : "Edit entry")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    bodyFocused = false
                    Task { await save() }
                } label: {
                    if saving {
                        ProgressView().tint(theme.accent)
                    } else {
                        Text("Save")
                            .font(LumenFont.headline)
                            .foregroundStyle(canSave ? theme.accent : theme.textTertiary)
                    }
                }
                .disabled(!canSave || saving)
                .accessibilityLabel(saving ? "Saving" : "Save entry")
            }
        }
        .task(id: editingId) { loadIfNeeded() }
    }

    private var canSave: Bool {
        !entry.title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    @ViewBuilder
    private var composer: some View {
        VStack(spacing: 16) {
            // Title
            VStack(alignment: .leading, spacing: 6) {
                Text("Title")
                    .font(LumenFont.caption)
                    .foregroundStyle(theme.textTertiary)
                TextField("A few words...", text: $entry.title)
                    .font(LumenFont.title)
                    .foregroundStyle(theme.textPrimary)
                    .submitLabel(.next)
                    .padding(14)
                    .background(theme.bgElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            // Mood
            VStack(alignment: .leading, spacing: 8) {
                Text("Mood")
                    .font(LumenFont.caption)
                    .foregroundStyle(theme.textTertiary)
                HStack(spacing: 10) {
                    ForEach(JournalEntry.Mood.allCases) { mood in
                        moodChip(mood)
                    }
                }
            }

            // Body
            VStack(alignment: .leading, spacing: 6) {
                Text("Notes")
                    .font(LumenFont.caption)
                    .foregroundStyle(theme.textTertiary)
                TextEditor(text: $entry.body)
                    .font(LumenFont.body)
                    .foregroundStyle(theme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .focused($bodyFocused)
                    .padding(10)
                    .frame(minHeight: 200)
                    .background(theme.bgElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            // Tags
            tagsSection

            // Save (also exposed in nav bar — duplicate is intentional for big-finger UX)
            PrimaryButton(
                editingId == nil ? "Save entry" : "Save changes",
                isLoading: saving,
                isEnabled: canSave,
                haptic: .success
            ) {
                bodyFocused = false
                Task { await save() }
            }
        }
    }

    private func moodChip(_ mood: JournalEntry.Mood) -> some View {
        let isSelected = entry.mood == mood
        return Button {
            Haptics.play(.light)
            entry.mood = mood
        } label: {
            VStack(spacing: 6) {
                Image(systemName: mood.symbol)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(isSelected ? theme.bgElevated : theme.accent)
                Text(mood.label)
                    .font(LumenFont.caption)
                    .foregroundStyle(isSelected ? theme.bgElevated : theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? theme.accent : theme.accentSoft)
            )
        }
        .buttonStyle(.pressable(scale: 0.94, haptic: .light))
    }

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tags")
                .font(LumenFont.caption)
                .foregroundStyle(theme.textTertiary)

            HStack {
                TextField("Add tag", text: $newTag)
                    .textInputAutocapitalization(.never)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(theme.bgElevated)
                    .clipShape(Capsule())
                    .submitLabel(.done)
                    .onSubmit(addTag)

                PrimaryButton(
                    kind: .tinted,
                    isEnabled: !newTag.trimmingCharacters(in: .whitespaces).isEmpty,
                    haptic: .light,
                    action: addTag
                ) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                }
                .frame(width: 56)
            }

            if entry.tags.isEmpty {
                Text("No tags yet")
                    .font(LumenFont.caption)
                    .foregroundStyle(theme.textTertiary)
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(entry.tags, id: \.self) { tag in
                        HStack(spacing: 6) {
                            Text("#\(tag)").font(LumenFont.caption)
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(theme.accentSoft)
                        .foregroundStyle(theme.accent)
                        .clipShape(Capsule())
                        .onTapGesture {
                            Haptics.play(.selection)
                            entry.tags.removeAll { $0 == tag }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Logic

    private func loadIfNeeded() {
        guard let id = editingId else {
            loadState = .loaded(entry)   // composing a new draft — show composer
            return
        }
        loadState = .loading
        Task {
            do {
                let all = try await journal.fetchAll()
                if let found = all.first(where: { $0.id == id }) {
                    entry = found
                    loadState = .loaded(found)
                } else {
                    loadState = .empty
                }
            } catch {
                loadState = .failed(error)
            }
        }
    }

    private func addTag() {
        let trimmed = newTag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !entry.tags.contains(trimmed) else { return }
        Haptics.play(.light)
        entry.tags.append(trimmed)
        newTag = ""
    }

    private func save() async {
        guard canSave else { return }
        saving = true
        defer { saving = false }
        do {
            try await journal.upsert(entry)
            app.showSuccess(editingId == nil ? "Entry saved" : "Changes saved")
            router.popToRoot(.journal)
        } catch {
            app.showError("Couldn't save your entry. Try again.")
        }
    }
}

// MARK: - Tiny flow layout for tag chips

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0
        for sub in subviews {
            let s = sub.sizeThatFits(.unspecified)
            if x + s.width > maxWidth {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            x += s.width + spacing
            lineHeight = max(lineHeight, s.height)
        }
        return CGSize(width: maxWidth, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, lineHeight: CGFloat = 0
        for sub in subviews {
            let s = sub.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX {
                x = bounds.minX
                y += lineHeight + spacing
                lineHeight = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            lineHeight = max(lineHeight, s.height)
        }
    }
}
