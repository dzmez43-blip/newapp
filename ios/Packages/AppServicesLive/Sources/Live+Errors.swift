import Foundation
import AppCore

enum LiveErrorMapper {
    /// Maps any framework error into a `DomainError` so the UI handles a
    /// stable, small set of cases. Unknown errors collapse to `.unknown`
    /// with a short description; we never bubble vendor-specific types up.
    static func map(_ error: any Error) -> DomainError {
        if let domain = error as? DomainError { return domain }

        let ns = error as NSError

        // Firebase NSError domains follow vendor naming. Map the ones we
        // can recognise, and drop opaque codes onto `.backend` otherwise.
        switch ns.domain {
        case "FIRAuthErrorDomain":
            return mapFirebaseAuth(ns)
        case "FIRFirestoreErrorDomain", "com.google.firebase.firestore":
            return mapFirestore(ns)
        case "FIRStorageErrorDomain":
            return mapFirebaseStorage(ns)
        case "RCPurchaseErrorDomain", "RCBackendErrorDomain":
            return mapRevenueCat(ns)
        case NSURLErrorDomain:
            return mapURLError(ns)
        default:
            return .unknown(ns.localizedDescription)
        }
    }

    private static func mapFirebaseAuth(_ ns: NSError) -> DomainError {
        // Firebase Auth error codes: 17005 user disabled, 17008 invalid email,
        // 17009 wrong password, 17011 user not found, 17020 network, 17999 internal.
        switch ns.code {
        case 17011, 17008: return .notFound
        case 17020:        return .offline
        case 17005:        return .notAuthorized
        default:           return .backend(ns.localizedDescription)
        }
    }

    private static func mapFirestore(_ ns: NSError) -> DomainError {
        switch ns.code {
        case 5:  return .notFound
        case 7:  return .notAuthorized
        case 8:  return .quotaExceeded(.items)
        case 14: return .offline
        case 16: return .notAuthenticated
        default: return .backend(ns.localizedDescription)
        }
    }

    private static func mapFirebaseStorage(_ ns: NSError) -> DomainError {
        switch ns.code {
        case -13010: return .notFound        // ObjectNotFound
        case -13013: return .notAuthorized   // Unauthenticated/Unauthorized
        case -13030: return .offline
        default:     return .backend(ns.localizedDescription)
        }
    }

    private static func mapRevenueCat(_ ns: NSError) -> DomainError {
        switch ns.code {
        case 1: return .cancelled
        case 7: return .offline
        default: return .backend(ns.localizedDescription)
        }
    }

    private static func mapURLError(_ ns: NSError) -> DomainError {
        switch ns.code {
        case NSURLErrorNotConnectedToInternet,
             NSURLErrorNetworkConnectionLost,
             NSURLErrorTimedOut:
            return .offline
        case NSURLErrorCancelled:
            return .cancelled
        default:
            return .backend(ns.localizedDescription)
        }
    }
}
