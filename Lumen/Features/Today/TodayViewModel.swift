//  TodayViewModel.swift
//  Lumen

import SwiftUI
import Combine

@MainActor
final class TodayViewModel: ObservableObject {
    @Published var state: Loadable<[JournalEntry]> = .idle
    @Published var streak: Int = 0
    @Published var todayMood: JournalEntry.Mood? = nil

    private weak var journal: JournalService?
    private var task: Task<Void, Never>?

    func bind(_ journal: JournalService) {
        self.journal = journal
    }

    func load() {
        task?.cancel()
        state = .loading
        task = Task { [weak self] in
            guard let self, let journal = self.journal else { return }
            do {
                let all = try await journal.fetchAll()
                if Task.isCancelled { return }
                let recent = Array(all.prefix(5))
                self.streak = Self.computeStreak(from: all)
                self.todayMood = Self.todayMood(from: all)
                self.state = recent.isEmpty ? .empty : .loaded(recent)
            } catch {
                if Task.isCancelled { return }
                self.state = .failed(error)
            }
        }
    }

    func cancel() {
        task?.cancel()
    }

    func quickLog(_ mood: JournalEntry.Mood) async {
        guard let journal else { return }
        var entry = JournalEntry.draft()
        entry.mood = mood
        entry.title = "Mood check-in"
        entry.body  = ""
        try? await journal.upsert(entry)
        load()
    }

    // MARK: - Helpers

    private static func computeStreak(from entries: [JournalEntry]) -> Int {
        guard !entries.isEmpty else { return 0 }
        let cal = Calendar.current
        let days = Set(entries.map { cal.startOfDay(for: $0.createdAt) })
        var streak = 0
        var cursor = cal.startOfDay(for: Date())
        while days.contains(cursor) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return streak
    }

    private static func todayMood(from entries: [JournalEntry]) -> JournalEntry.Mood? {
        let cal = Calendar.current
        return entries
            .filter { cal.isDateInToday($0.createdAt) }
            .max(by: { $0.updatedAt < $1.updatedAt })?
            .mood
    }
}
