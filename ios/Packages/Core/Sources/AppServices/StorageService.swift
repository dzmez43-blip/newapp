import Foundation
import AppCore

/// Blob storage port (images, audio, thumbnails). Backed by Firebase Storage
/// in production; in-memory in tests.
public protocol StorageService: Sendable {
    /// Upload bytes and return a stable storage path.
    /// `path` is suggested; the implementation may rewrite it (e.g.
    /// prefix with the user uid for security rules).
    func upload(_ data: Data, suggestedPath: String, mimeType: String, ownedBy userId: User.ID) async throws -> String

    /// Download bytes for a path. Throws `DomainError.notFound` if missing.
    func download(_ path: String) async throws -> Data

    /// Permanent delete. Best-effort.
    func delete(_ path: String) async throws

    /// A presigned URL for a path, suitable for `<img src>`-style display.
    /// May expire; callers should not cache it for long.
    func temporaryURL(for path: String, ttl: TimeInterval) async throws -> URL
}
