import Foundation
import AppCore

public final class InMemoryStorageService: StorageService, @unchecked Sendable {
    private let blobs = Locked<[String: Data]>([:])

    public init() {}

    public func upload(
        _ data: Data,
        suggestedPath: String,
        mimeType: String,
        ownedBy userId: User.ID
    ) async throws -> String {
        // Mimic the real service's behavior: prefix with the user uid so
        // the path matches what Firebase Storage rules will enforce.
        let path = "users/\(userId.raw)/\(suggestedPath)"
        blobs.write { $0[path] = data }
        return path
    }

    public func download(_ path: String) async throws -> Data {
        guard let data = blobs.read({ $0[path] }) else { throw DomainError.notFound }
        return data
    }

    public func delete(_ path: String) async throws {
        blobs.write { $0[path] = nil }
    }

    public func temporaryURL(for path: String, ttl: TimeInterval) async throws -> URL {
        guard blobs.read({ $0[path] }) != nil else { throw DomainError.notFound }
        // Synthesize a URL that round-trips the path; tests don't actually fetch it.
        let escaped = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        guard let url = URL(string: "memory://blob/\(escaped)") else {
            throw DomainError.unknown("could not synthesize URL")
        }
        return url
    }
}
