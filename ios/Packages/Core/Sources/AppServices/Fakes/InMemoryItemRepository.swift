import Foundation
import AppCore

public final class InMemoryItemRepository: ItemRepository, @unchecked Sendable {
    private let storage = Locked<[VaultItem.ID: VaultItem]>([:])
    private let broadcasters = Locked<[User.ID: AsyncBroadcaster<[VaultItem]>]>([:])

    public init(seed: [VaultItem] = []) {
        storage.write { dict in
            for item in seed { dict[item.id] = item }
        }
        // Force initial broadcast for any owners present in the seed.
        let owners = Set(seed.map(\.ownerId))
        for owner in owners { broadcastNow(for: owner) }
    }

    public func observeAll(ownedBy userId: User.ID) -> AsyncStream<[VaultItem]> {
        let broadcaster = broadcaster(for: userId)
        broadcastNow(for: userId)
        return broadcaster.subscribe()
    }

    public func fetch(_ id: VaultItem.ID) async throws -> VaultItem? {
        storage.read { $0[id]?.deletedAt == nil ? $0[id] : nil }
    }

    public func page(
        ownedBy userId: User.ID,
        filter: ItemFilter,
        limit: Int,
        cursor: ItemPageCursor?
    ) async throws -> ItemPage {
        let all = sortedItems(for: userId).filter { filter.matches($0) }
        let offset = cursor.flatMap { Int($0.opaque) } ?? 0
        let slice = all.dropFirst(offset).prefix(limit)
        let nextCursor: ItemPageCursor? = (offset + slice.count) < all.count
            ? ItemPageCursor(String(offset + slice.count))
            : nil
        return ItemPage(items: Array(slice), next: nextCursor)
    }

    public func upsert(_ item: VaultItem) async throws {
        var stored = item
        stored.updatedAt = Date()
        storage.write { $0[stored.id] = stored }
        broadcastNow(for: stored.ownerId)
    }

    public func softDelete(_ id: VaultItem.ID) async throws {
        guard let owner = storage.write(by: id, mutate: { $0.deletedAt = Date() }) else {
            throw DomainError.notFound
        }
        broadcastNow(for: owner)
    }

    public func hardDelete(_ id: VaultItem.ID) async throws {
        let owner = storage.write { dict -> User.ID? in
            let owner = dict[id]?.ownerId
            dict[id] = nil
            return owner
        }
        if let owner { broadcastNow(for: owner) }
    }

    public func count(ownedBy userId: User.ID) async throws -> Int {
        storage.read {
            $0.values.lazy.filter { $0.ownerId == userId && $0.deletedAt == nil }.count
        }
    }

    // MARK: - private

    private func sortedItems(for userId: User.ID) -> [VaultItem] {
        storage.read {
            $0.values
                .filter { $0.ownerId == userId && $0.deletedAt == nil }
                .sorted { $0.createdAt > $1.createdAt }
        }
    }

    private func broadcaster(for userId: User.ID) -> AsyncBroadcaster<[VaultItem]> {
        broadcasters.write { dict in
            if let existing = dict[userId] { return existing }
            let new = AsyncBroadcaster<[VaultItem]>(replayLast: true)
            dict[userId] = new
            return new
        }
    }

    private func broadcastNow(for userId: User.ID) {
        let snapshot = sortedItems(for: userId)
        broadcaster(for: userId).send(snapshot)
    }
}

private extension Locked where Value == [VaultItem.ID: VaultItem] {
    /// Helper: mutate a single item in-place and return its owner.
    func write(by id: VaultItem.ID, mutate: (inout VaultItem) -> Void) -> User.ID? {
        write { dict -> User.ID? in
            guard var item = dict[id] else { return nil }
            mutate(&item)
            dict[id] = item
            return item.ownerId
        }
    }
}
