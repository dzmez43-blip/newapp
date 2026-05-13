//  JournalService.swift
//  Lumen
//
//  Local-first journal store. Persists to Documents/journal.json so the app
//  works offline. Async API mirrors a server so it's drop-in-replaceable.

import Foundation

struct JournalEntry: Identifiable, Codable, Hashable {
    let id: UUID
    var createdAt: Date
    var updatedAt: Date
    var title: String
    var body: String
    var mood: Mood
    var tags: [String]
    var coverImageURL: URL?

    enum Mood: String, Codable, CaseIterable, Identifiable {
        case great, good, okay, low, awful
        var id: String { rawValue }
        var label: String {
            switch self {
            case .great: return "Great"
            case .good:  return "Good"
            case .okay:  return "Okay"
            case .low:   return "Low"
            case .awful: return "Awful"
            }
        }
        var symbol: String {
            switch self {
            case .great: return "sun.max.fill"
            case .good:  return "cloud.sun.fill"
            case .okay:  return "cloud.fill"
            case .low:   return "cloud.rain.fill"
            case .awful: return "cloud.bolt.rain.fill"
            }
        }
        var score: Int {
            switch self {
            case .great: return 5
            case .good:  return 4
            case .okay:  return 3
            case .low:   return 2
            case .awful: return 1
            }
        }
    }

    static func draft() -> JournalEntry {
        let now = Date()
        return JournalEntry(
            id: UUID(),
            createdAt: now,
            updatedAt: now,
            title: "",
            body: "",
            mood: .okay,
            tags: [],
            coverImageURL: nil
        )
    }
}

enum JournalError: LocalizedError {
    case notFound
    case ioFailure(String)
    var errorDescription: String? {
        switch self {
        case .notFound:           return "Entry not found."
        case .ioFailure(let msg): return "Couldn't save: \(msg)"
        }
    }
}

@MainActor
final class JournalService: ObservableObject {
    @Published private(set) var entries: [JournalEntry] = []

    private let fileURL: URL
    private let queue = DispatchQueue(label: "app.lumen.journal-io", qos: .userInitiated)

    /// Set to true in tests/previews to force errors on demand.
    var simulateFailure: Bool = false

    init(filename: String = "journal.json") {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.fileURL = dir.appendingPathComponent(filename)
        self.entries = (try? loadFromDisk()) ?? Self.seed()
    }

    // MARK: - Async API (with deliberate latency to surface skeletons)

    func fetchAll() async throws -> [JournalEntry] {
        try await Task.sleep(nanoseconds: 450_000_000)
        if simulateFailure { throw JournalError.ioFailure("simulated") }
        return entries.sorted { $0.updatedAt > $1.updatedAt }
    }

    func search(_ query: String) async throws -> [JournalEntry] {
        try await Task.sleep(nanoseconds: 200_000_000)
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return try await fetchAll() }
        return entries
            .filter {
                $0.title.lowercased().contains(q)
                || $0.body.lowercased().contains(q)
                || $0.tags.contains(where: { $0.lowercased().contains(q) })
            }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func upsert(_ entry: JournalEntry) async throws {
        try await Task.sleep(nanoseconds: 250_000_000)
        if simulateFailure { throw JournalError.ioFailure("simulated") }
        var copy = entry
        copy.updatedAt = Date()
        if let idx = entries.firstIndex(where: { $0.id == copy.id }) {
            entries[idx] = copy
        } else {
            entries.insert(copy, at: 0)
        }
        try persist()
    }

    func delete(_ id: UUID) async throws {
        try await Task.sleep(nanoseconds: 150_000_000)
        entries.removeAll { $0.id == id }
        try persist()
    }

    // MARK: - Persistence

    private func loadFromDisk() throws -> [JournalEntry] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([JournalEntry].self, from: data)
    }

    private func persist() throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(entries)
        try data.write(to: fileURL, options: .atomic)
    }

    // MARK: - Seed (so the app feels alive on first launch)

    private static func seed() -> [JournalEntry] {
        let cal = Calendar.current
        func d(_ days: Int) -> Date { cal.date(byAdding: .day, value: -days, to: Date())! }
        return [
            JournalEntry(id: UUID(), createdAt: d(0), updatedAt: d(0),
                         title: "Quiet morning",
                         body: "Coffee before sunrise. Calm.",
                         mood: .good, tags: ["calm", "morning"], coverImageURL: nil),
            JournalEntry(id: UUID(), createdAt: d(1), updatedAt: d(1),
                         title: "Long walk",
                         body: "Took the long route home. Cleared my head.",
                         mood: .great, tags: ["walk", "outdoors"], coverImageURL: nil),
            JournalEntry(id: UUID(), createdAt: d(3), updatedAt: d(3),
                         title: "Stuck on a bug",
                         body: "Spent the day on a stubborn race condition.",
                         mood: .low, tags: ["work"], coverImageURL: nil)
        ]
    }
}
