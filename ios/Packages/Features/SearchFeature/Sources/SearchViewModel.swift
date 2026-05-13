#if canImport(SwiftUI)
import Foundation
import Observation
import AppCore
import AppServices

@MainActor
@Observable
public final class SearchViewModel {
    public enum Phase {
        case idle
        case searching
        case results([SearchResult])
        case failure(DomainError)
    }

    public private(set) var query: String = ""
    public private(set) var phase: Phase = .idle

    private let userId: User.ID
    private let search: any SearchService
    private let analytics: any AnalyticsService
    private var debounceTask: Task<Void, Never>?
    private var openHandler: ((SearchResult) -> Void)?

    public init(
        userId: User.ID,
        search: any SearchService,
        analytics: any AnalyticsService,
        onOpen: ((SearchResult) -> Void)? = nil
    ) {
        self.userId = userId
        self.search = search
        self.analytics = analytics
        self.openHandler = onOpen
    }

    public func updateQuery(_ next: String) {
        query = next
        debounceTask?.cancel()
        let trimmed = next.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            phase = .idle
            return
        }
        debounceTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard !Task.isCancelled else { return }
            await self?.runSearch()
        }
    }

    public func runSearch() async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { phase = .idle; return }

        phase = .searching
        let start = Date()
        do {
            let results = try await search.search(SearchQuery(text: trimmed), ownedBy: userId)
            phase = .results(results)
            let latency = Int(Date().timeIntervalSince(start) * 1000)
            analytics.track(.searchPerformed(
                queryLength: trimmed.count,
                resultCount: results.count,
                latencyMs: latency
            ))
        } catch let domain as DomainError {
            phase = .failure(domain)
        } catch {
            phase = .failure(.unknown(error.localizedDescription))
        }
    }

    public func openResult(_ result: SearchResult) {
        if case .results(let all) = phase, let rank = all.firstIndex(where: { $0.id == result.id }) {
            analytics.track(.searchResultOpened(rank: rank + 1))
        }
        openHandler?(result)
    }
}
#endif
