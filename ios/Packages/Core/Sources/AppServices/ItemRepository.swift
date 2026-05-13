import Foundation
import AppCore

/// CRUD over `VaultItem`. Backed locally by SwiftData and remotely by
/// Firestore via `SyncService`. Features only ever talk to this protocol.
public protocol ItemRepository: Sendable {
    /// All non-deleted items, newest first. Emits whenever the underlying
    /// store changes.
    func observeAll(ownedBy userId: User.ID) -> AsyncStream<[VaultItem]>

    /// Single item by id, or `nil` if not found / soft-deleted.
    func fetch(_ id: VaultItem.ID) async throws -> VaultItem?

    /// Page of items, optionally filtered. Used by the vault list when
    /// the dataset is too large to stream entirely.
    func page(
        ownedBy userId: User.ID,
        filter: ItemFilter,
        limit: Int,
        cursor: ItemPageCursor?
    ) async throws -> ItemPage

    /// Insert or update. Sets `updatedAt = Date()` server-side regardless
    /// of what the caller passed.
    func upsert(_ item: VaultItem) async throws

    /// Soft-delete. The row sticks around with `deletedAt` set so other
    /// devices can converge; a backend job hard-deletes after 30 days.
    func softDelete(_ id: VaultItem.ID) async throws

    /// Permanently remove (used by "delete account" flow).
    func hardDelete(_ id: VaultItem.ID) async throws

    /// Total non-deleted item count for the user. Used to gate quota.
    func count(ownedBy userId: User.ID) async throws -> Int
}

public struct ItemFilter: Hashable, Sendable {
    public var kinds: Set<ItemKind>
    public var sources: Set<ItemSource>
    public var tags: Set<Tag.ID>
    public var collections: Set<Collection.ID>
    public var processing: Set<ProcessingState>
    public var dateRange: ClosedRange<Date>?

    public init(
        kinds: Set<ItemKind> = [],
        sources: Set<ItemSource> = [],
        tags: Set<Tag.ID> = [],
        collections: Set<Collection.ID> = [],
        processing: Set<ProcessingState> = [],
        dateRange: ClosedRange<Date>? = nil
    ) {
        self.kinds = kinds
        self.sources = sources
        self.tags = tags
        self.collections = collections
        self.processing = processing
        self.dateRange = dateRange
    }

    public static let none = ItemFilter()

    public func matches(_ item: VaultItem) -> Bool {
        if !kinds.isEmpty, !kinds.contains(item.kind) { return false }
        if !sources.isEmpty, !sources.contains(item.source) { return false }
        if !tags.isEmpty, item.tags.isDisjoint(with: tags) { return false }
        if !collections.isEmpty, item.collections.isDisjoint(with: collections) { return false }
        if !processing.isEmpty, !processing.contains(item.processing) { return false }
        if let dateRange, !dateRange.contains(item.createdAt) { return false }
        return true
    }
}

public struct ItemPageCursor: Hashable, Sendable {
    public let opaque: String
    public init(_ opaque: String) { self.opaque = opaque }
}

public struct ItemPage: Sendable {
    public let items: [VaultItem]
    public let next: ItemPageCursor?

    public init(items: [VaultItem], next: ItemPageCursor?) {
        self.items = items
        self.next = next
    }
}
