import Foundation
import AppCore
import AppServices
import FirebaseStorage

public final class LiveStorageService: StorageService, @unchecked Sendable {
    private let storage: Storage

    public init(storage: Storage = Storage.storage()) {
        self.storage = storage
    }

    public func upload(
        _ data: Data,
        suggestedPath: String,
        mimeType: String,
        ownedBy userId: User.ID
    ) async throws -> String {
        let path = "users/\(userId.raw)/\(suggestedPath)"
        let ref = storage.reference(withPath: path)
        let metadata = StorageMetadata()
        metadata.contentType = mimeType
        do {
            _ = try await ref.putDataAsync(data, metadata: metadata)
            return path
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func download(_ path: String) async throws -> Data {
        let ref = storage.reference(withPath: path)
        do {
            return try await ref.data(maxSize: 50 * 1024 * 1024)
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func delete(_ path: String) async throws {
        do {
            try await storage.reference(withPath: path).delete()
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }

    public func temporaryURL(for path: String, ttl: TimeInterval) async throws -> URL {
        // Firebase Storage download URLs are long-lived tokens, not
        // expiring presigned URLs. The `ttl` is honored by callers caching
        // the result; we hand back the canonical download URL.
        do {
            return try await storage.reference(withPath: path).downloadURL()
        } catch {
            throw LiveErrorMapper.map(error)
        }
    }
}
