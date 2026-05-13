import Foundation

/// What the user is asking for.
public struct SearchQuery: Hashable, Sendable {
    public var text: String
    public var kinds: Set<ItemKind>
    public var sources: Set<ItemSource>
    public var tags: Set<Tag.ID>
    public var dateRange: ClosedRange<Date>?
    public var limit: Int

    public init(
        text: String,
        kinds: Set<ItemKind> = [],
        sources: Set<ItemSource> = [],
        tags: Set<Tag.ID> = [],
        dateRange: ClosedRange<Date>? = nil,
        limit: Int = 20
    ) {
        self.text = text
        self.kinds = kinds
        self.sources = sources
        self.tags = tags
        self.dateRange = dateRange
        self.limit = limit
    }

    public var isEmpty: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && kinds.isEmpty && sources.isEmpty && tags.isEmpty && dateRange == nil
    }

    /// Apply non-text filters to a candidate item. Used both server-side
    /// (when post-filtering) and on-device.
    public func matches(_ item: VaultItem) -> Bool {
        if !kinds.isEmpty, !kinds.contains(item.kind) { return false }
        if !sources.isEmpty, !sources.contains(item.source) { return false }
        if !tags.isEmpty, item.tags.isDisjoint(with: tags) { return false }
        if let dateRange, !dateRange.contains(item.createdAt) { return false }
        return true
    }
}

/// One result from a search. Score is normalized to `[0, 1]` after fusion.
public struct SearchResult: Hashable, Sendable, Identifiable {
    public var item: VaultItem
    public var score: Float
    public var matchedSnippet: String?

    public var id: VaultItem.ID { item.id }

    public init(item: VaultItem, score: Float, matchedSnippet: String? = nil) {
        self.item = item
        self.score = score
        self.matchedSnippet = matchedSnippet
    }
}
