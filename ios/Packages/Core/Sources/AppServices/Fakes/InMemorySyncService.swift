import Foundation
import AppCore

public final class InMemorySyncService: SyncService, @unchecked Sendable {
    private let broadcaster = AsyncBroadcaster<SyncStatus>(replayLast: true)

    public init() {
        broadcaster.send(SyncStatus(phase: .idle))
    }

    public var status: AsyncStream<SyncStatus> { broadcaster.subscribe() }

    public func start(for userId: User.ID) async {
        broadcaster.send(SyncStatus(phase: .idle, lastSuccessfulAt: Date()))
    }

    public func stop() async {
        broadcaster.send(SyncStatus(phase: .idle))
    }

    public func reconcileNow() async throws {
        broadcaster.send(SyncStatus(phase: .syncing))
        try await Task.sleep(nanoseconds: 50_000_000)
        broadcaster.send(SyncStatus(phase: .idle, lastSuccessfulAt: Date()))
    }
}
