import Foundation

/// Multicast helper. Every call to `subscribe` returns a fresh AsyncStream
/// that receives every value yielded after subscription, plus the most
/// recent value if `replayLast` is true.
///
/// We use this in fakes (and could in live services too) instead of hand-
/// rolling continuation lists per service.
final class AsyncBroadcaster<Element: Sendable>: @unchecked Sendable {
    private struct Subscriber {
        let id: UUID
        let continuation: AsyncStream<Element>.Continuation
    }

    private let lock = NSLock()
    private var subscribers: [Subscriber] = []
    private var lastValue: Element?
    private let replayLast: Bool

    init(replayLast: Bool = true) {
        self.replayLast = replayLast
    }

    func subscribe() -> AsyncStream<Element> {
        AsyncStream { continuation in
            let sub = Subscriber(id: UUID(), continuation: continuation)
            lock.lock()
            subscribers.append(sub)
            let replay = lastValue
            let shouldReplay = replayLast
            lock.unlock()
            if shouldReplay, let replay { continuation.yield(replay) }
            continuation.onTermination = { [weak self] _ in
                self?.remove(id: sub.id)
            }
        }
    }

    func send(_ value: Element) {
        lock.lock()
        lastValue = value
        let snapshot = subscribers
        lock.unlock()
        for sub in snapshot { sub.continuation.yield(value) }
    }

    func currentValue() -> Element? {
        lock.lock(); defer { lock.unlock() }
        return lastValue
    }

    private func remove(id: UUID) {
        lock.lock(); defer { lock.unlock() }
        subscribers.removeAll { $0.id == id }
    }
}
