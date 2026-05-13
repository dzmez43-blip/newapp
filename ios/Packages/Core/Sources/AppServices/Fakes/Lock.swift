import Foundation

/// Tiny mutex around a value. Used inside fakes so they are `Sendable`
/// without needing an actor (which would force every accessor to be async,
/// even synchronous reads). For production we'd reach for `OSAllocatedUnfairLock`,
/// but that's Apple-platform only; this works on Linux for tests.
final class Locked<Value>: @unchecked Sendable {
    private var value: Value
    private let lock = NSLock()

    init(_ initialValue: Value) { self.value = initialValue }

    func read<R>(_ body: (Value) throws -> R) rethrows -> R {
        lock.lock(); defer { lock.unlock() }
        return try body(value)
    }

    @discardableResult
    func write<R>(_ body: (inout Value) throws -> R) rethrows -> R {
        lock.lock(); defer { lock.unlock() }
        return try body(&value)
    }
}
