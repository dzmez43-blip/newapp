import Foundation

/// Strongly-typed identifiers prevent mixing IDs across entities at the
/// type level. `VaultItem.ID` is not assignable to `User.ID`.
public struct Identifier<Subject>: Hashable, Sendable, Codable, CustomStringConvertible {
    public let raw: String

    public init(_ raw: String) { self.raw = raw }

    public var description: String { raw }

    /// Generate a fresh identifier. Uses lowercase UUID without dashes for
    /// compactness in URLs and Firestore document keys.
    public static func generate() -> Self {
        Self(UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: ""))
    }
}

extension Identifier: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) { self.raw = value }
}
