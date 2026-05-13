import Foundation
import AppCore

/// The semantic search port. Implementations decide whether to use the
/// on-device embedding model, the cloud one, or both. The feature layer
/// calls `search` and renders.
public protocol SearchService: Sendable {
    /// Run a search. Implementation is expected to fuse semantic and
    /// lexical signals and apply filters. Returns within the limit set on
    /// the query.
    func search(_ query: SearchQuery, ownedBy userId: User.ID) async throws -> [SearchResult]

    /// Build or refresh the index for one item. Call after capture or edit.
    func index(_ item: VaultItem) async throws

    /// Drop an item from the index (e.g. on delete).
    func deindex(_ itemId: VaultItem.ID) async throws

    /// Reset the entire index for a user. Used after a sign-in switch or
    /// destructive sync conflict.
    func rebuild(ownedBy userId: User.ID) async throws
}
