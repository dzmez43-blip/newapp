#if canImport(SwiftUI)
import Foundation
import Observation
import AppCore
import AppServices

@MainActor
@Observable
public final class VaultViewModel {
    public enum Phase {
        case loading
        case empty
        case loaded([VaultItem])
        case failure(DomainError)
    }

    public var phase: Phase = .loading
    public var filter = ItemFilter()
    public var searchActive = false

    private let userId: User.ID
    private let items: any ItemRepository
    private let analytics: any AnalyticsService
    private var observeTask: Task<Void, Never>?

    public init(
        userId: User.ID,
        items: any ItemRepository,
        analytics: any AnalyticsService
    ) {
        self.userId = userId
        self.items = items
        self.analytics = analytics
    }

    public func onAppear() {
        guard observeTask == nil else { return }
        observeTask = Task { [items, userId] in
            for await snapshot in items.observeAll(ownedBy: userId) {
                await MainActor.run { self.apply(snapshot) }
            }
        }
    }

    public func onDisappear() {
        observeTask?.cancel()
        observeTask = nil
    }

    public func delete(_ item: VaultItem) async {
        do {
            try await items.softDelete(item.id)
        } catch let error as DomainError {
            phase = .failure(error)
        } catch {
            phase = .failure(.unknown(error.localizedDescription))
        }
    }

    public func setKindFilter(_ kind: ItemKind?) {
        if let kind {
            filter.kinds = [kind]
        } else {
            filter.kinds = []
        }
    }

    private func apply(_ snapshot: [VaultItem]) {
        let visible = snapshot.filter { filter.matches($0) }
        if visible.isEmpty {
            phase = snapshot.isEmpty ? .empty : .loaded([])
        } else {
            phase = .loaded(visible)
        }
    }
}
#endif
