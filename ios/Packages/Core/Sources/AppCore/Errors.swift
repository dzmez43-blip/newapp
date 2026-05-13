import Foundation

/// Domain-level error type. Service implementations map their native errors
/// (Firebase, RevenueCat, URLSession) into this so the UI handles a small,
/// stable set of cases.
public enum DomainError: Error, Hashable, Sendable {
    case notAuthenticated
    case notAuthorized
    case notFound
    case quotaExceeded(QuotaKind)
    case rateLimited(retryAfter: TimeInterval?)
    case offline
    case validation(field: String, reason: String)
    case conflict
    case decoding(String)
    case backend(String)
    case cancelled
    case unknown(String)

    public enum QuotaKind: String, Hashable, Sendable {
        case items
        case storageBytes
        case cloudEmbeddings
    }
}

extension DomainError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "You need to sign in to do that."
        case .notAuthorized:
            return "You don't have permission for that action."
        case .notFound:
            return "We couldn't find what you were looking for."
        case .quotaExceeded(let kind):
            switch kind {
            case .items:            return "You've hit the free-tier item limit. Upgrade to Pro to keep saving."
            case .storageBytes:     return "Out of storage space. Delete some items or upgrade."
            case .cloudEmbeddings:  return "Cloud search quota reached. On-device search still works."
            }
        case .rateLimited:
            return "Too many requests right now. Try again in a moment."
        case .offline:
            return "You're offline. We'll sync when you're back online."
        case .validation(let field, let reason):
            return "\(field): \(reason)"
        case .conflict:
            return "This item changed on another device. Pull to refresh."
        case .decoding(let detail):
            return "We couldn't read that data. (\(detail))"
        case .backend(let detail):
            return "Server error. (\(detail))"
        case .cancelled:
            return "Cancelled."
        case .unknown(let detail):
            return "Something went wrong. (\(detail))"
        }
    }
}
