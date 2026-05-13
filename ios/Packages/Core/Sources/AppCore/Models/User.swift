import Foundation

public struct User: Hashable, Sendable, Codable, Identifiable {
    public typealias ID = Identifier<User>

    public var id: ID
    public var displayName: String?
    public var email: String?
    public var isAnonymous: Bool
    public var createdAt: Date
    public var subscription: SubscriptionStatus

    public init(
        id: ID,
        displayName: String? = nil,
        email: String? = nil,
        isAnonymous: Bool = true,
        createdAt: Date = Date(),
        subscription: SubscriptionStatus = .free
    ) {
        self.id = id
        self.displayName = displayName
        self.email = email
        self.isAnonymous = isAnonymous
        self.createdAt = createdAt
        self.subscription = subscription
    }

    public var hasProEntitlement: Bool {
        subscription.isActive
    }
}
