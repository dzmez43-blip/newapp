import Foundation

public struct Tag: Hashable, Sendable, Codable, Identifiable {
    public typealias ID = Identifier<Tag>

    public var id: ID
    public var ownerId: User.ID
    public var name: String
    public var colorHex: String?
    public var createdAt: Date

    /// `true` if this tag was suggested by the auto-tagging pipeline rather
    /// than created by the user. Auto tags can be promoted to user tags.
    public var isAutomatic: Bool

    public init(
        id: ID = .generate(),
        ownerId: User.ID,
        name: String,
        colorHex: String? = nil,
        createdAt: Date = Date(),
        isAutomatic: Bool = false
    ) {
        self.id = id
        self.ownerId = ownerId
        self.name = name
        self.colorHex = colorHex
        self.createdAt = createdAt
        self.isAutomatic = isAutomatic
    }
}

/// A user-curated set of items. Distinct from tags: a Collection has a name,
/// an order, and an optional cover.
public struct Collection: Hashable, Sendable, Codable, Identifiable {
    public typealias ID = Identifier<Collection>

    public var id: ID
    public var ownerId: User.ID
    public var name: String
    public var coverItemId: VaultItem.ID?
    public var sortIndex: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: ID = .generate(),
        ownerId: User.ID,
        name: String,
        coverItemId: VaultItem.ID? = nil,
        sortIndex: Int = 0,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.ownerId = ownerId
        self.name = name
        self.coverItemId = coverItemId
        self.sortIndex = sortIndex
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
