//  InsightsViewModel.swift
//  Lumen

import SwiftUI
import Combine

struct DailyMoodPoint: Identifiable, Hashable {
    let id = UUID()
    let date: Date
    let avgScore: Double          // 1.0 ... 5.0
    let count: Int
}

struct TagCount: Identifiable, Hashable {
    let id: String                // tag name
    let count: Int
}

struct InsightsSnapshot: Hashable {
    let mood: [DailyMoodPoint]    // last 14 days
    let tags: [TagCount]          // top 6
    let totalEntries: Int
    let avgMood: Double
    let bestDay: Date?
}

@MainActor
final class InsightsViewModel: ObservableObject {
    @Published var state: Loadable<InsightsSnapshot> = .idle

    private weak var journal: JournalService?
    private var task: Task<Void, Never>?

    func bind(_ journal: JournalService) { self.journal = journal }

    func load() {
        task?.cancel()
        state = .loading
        task = Task { [weak self] in
            guard let self, let journal = self.journal else { return }
            do {
                let entries = try await journal.fetchAll()
                if Task.isCancelled { return }
                guard !entries.isEmpty else {
                    self.state = .empty
                    return
                }
                self.state = .loaded(Self.snapshot(from: entries))
            } catch {
                if Task.isCancelled { return }
                self.state = .failed(error)
            }
        }
    }

    func cancel() { task?.cancel() }

    static func snapshot(from entries: [JournalEntry]) -> InsightsSnapshot {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var byDay: [Date: [JournalEntry]] = [:]
        for e in entries {
            let day = cal.startOfDay(for: e.createdAt)
            byDay[day, default: []].append(e)
        }
        let mood: [DailyMoodPoint] = (0..<14).reversed().compactMap { offset in
            guard let day = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let entriesForDay = byDay[day] ?? []
            guard !entriesForDay.isEmpty else {
                return DailyMoodPoint(date: day, avgScore: 0, count: 0)
            }
            let avg = Double(entriesForDay.map { $0.mood.score }.reduce(0, +)) / Double(entriesForDay.count)
            return DailyMoodPoint(date: day, avgScore: avg, count: entriesForDay.count)
        }
        var tagCounts: [String: Int] = [:]
        for e in entries {
            for t in e.tags { tagCounts[t, default: 0] += 1 }
        }
        let tags = tagCounts
            .map { TagCount(id: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
            .prefix(6)

        let scored = entries.map { Double($0.mood.score) }
        let avgMood = scored.isEmpty ? 0 : scored.reduce(0, +) / Double(scored.count)
        let bestDay = mood.filter { $0.count > 0 }.max(by: { $0.avgScore < $1.avgScore })?.date

        return InsightsSnapshot(
            mood: mood,
            tags: Array(tags),
            totalEntries: entries.count,
            avgMood: avgMood,
            bestDay: bestDay
        )
    }
}
