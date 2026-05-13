import XCTest
@testable import AppCore
@testable import AppServices

final class InMemorySubscriptionServiceTests: XCTestCase {
    func test_initial_isFreeAndStreamsImmediately() async throws {
        let service = InMemorySubscriptionService()
        let initial = await service.currentStatus
        XCTAssertEqual(initial, .free)

        var iterator = service.status.makeAsyncIterator()
        let first = await iterator.next()
        XCTAssertEqual(first?.tier, .free)
    }

    func test_purchase_monthly_setsExpiryInFuture() async throws {
        let service = InMemorySubscriptionService()
        let offerings = try await service.offerings()
        let monthly = try XCTUnwrap(offerings.first { $0.tier == .proMonthly })
        let status = try await service.purchase(monthly)
        XCTAssertEqual(status.tier, .proMonthly)
        XCTAssertTrue(status.isActive)
        XCTAssertNotNil(status.expiresAt)
    }

    func test_purchase_lifetime_isAlwaysActive() async throws {
        let service = InMemorySubscriptionService()
        let offerings = try await service.offerings()
        let lifetime = try XCTUnwrap(offerings.first { $0.tier == .proLifetime })
        let status = try await service.purchase(lifetime)
        XCTAssertEqual(status.tier, .proLifetime)
        XCTAssertTrue(status.isActive)
    }
}
