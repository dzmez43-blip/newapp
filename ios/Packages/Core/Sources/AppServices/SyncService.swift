import Foundation
import AppCore

/// Drives the local <-> cloud reconciliation loop. The local SwiftData
/// store is the source of truth on-device; this service mirrors changes
/// up to Firestore and pulls remote changes down.
public protocol SyncService: Sendable {
    /// Begin syncing for the given user. Idempotent. Cancels any prior
    /// session for a different user.
    func start(for userId: User.ID) async

    /// Stop syncing. Use on sign-out.
    func stop() async

    /// Snapshot of sync health. Stream emits whenever the state changes.
    var status: AsyncStream<SyncStatus> { get }

    /// Force a one-shot reconcile. Useful on pull-to-refresh.
    func reconcileNow() async throws
}

public struct SyncStatus: Hashable, Sendable {
    public enum Phase: Hashable, Sendable {
        case idle
        case syncing
        case error(DomainError)
    }

    public var phase: Phase
    public var lastSuccessfulAt: Date?
    public var pendingUploadCount: Int
    public var pendingDownloadCount: Int

    public init(
        phase: Phase = .idle,
        lastSuccessfulAt: Date? = nil,
        pendingUploadCount: Int = 0,
        pendingDownloadCount: Int = 0
    ) {
        self.phase = phase
        self.lastSuccessfulAt = lastSuccessfulAt
        self.pendingUploadCount = pendingUploadCount
        self.pendingDownloadCount = pendingDownloadCount
    }
}
