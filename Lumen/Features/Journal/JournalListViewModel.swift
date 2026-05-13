//  JournalListViewModel.swift
//  Lumen

import SwiftUI
import Combine

@MainActor
final class JournalListViewModel: ObservableObject {
    @Published var state: Loadable<[JournalEntry]> = .idle

    private weak var journal: JournalService?
    private var task: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    func bind(_ journal: JournalService, search: DebouncedText) {
        self.journal = journal
        // Re-run query whenever debounced text changes (300ms).
        search.$debounced
            .removeDuplicates()
            .sink { [weak self] q in
                self?.run(query: q)
            }
            .store(in: &cancellables)
    }

    func load(query: String = "") {
        run(query: query)
    }

    private func run(query: String) {
        task?.cancel()
        state = .loading
        task = Task { [weak self] in
            guard let self, let journal = self.journal else { return }
            do {
                let results = try await journal.search(query)
                if Task.isCancelled { return }
                self.state = results.isEmpty ? .empty : .loaded(results)
            } catch {
                if Task.isCancelled { return }
                self.state = .failed(error)
            }
        }
    }

    func cancel() {
        task?.cancel()
    }

    func delete(_ id: UUID) async {
        guard let journal else { return }
        try? await journal.delete(id)
        run(query: "")
    }
}
