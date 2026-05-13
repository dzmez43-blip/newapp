import XCTest
@testable import AppCore

final class SubscriptionTests: XCTestCase {
    func test_free_isNotActive() {
        XCTAssertFalse(SubscriptionStatus.free.isActive)
    }

    func test_lifetime_isAlwaysActive() {
        let s = SubscriptionStatus(tier: .proLifetime)
        XCTAssertTrue(s.isActive)
    }

    func test_proMonthly_activeWhenNotExpired() {
        let future = Date().addingTimeInterval(60 * 60 * 24 * 30)
        let s = SubscriptionStatus(tier: .proMonthly, expiresAt: future, willRenew: true)
        XCTAssertTrue(s.isActive)
    }

    func test_proAnnual_inactiveAfterExpiry() {
        let past = Date().addingTimeInterval(-60 * 60 * 24)
        let s = SubscriptionStatus(tier: .proAnnual, expiresAt: past)
        XCTAssertFalse(s.isActive)
    }

    func test_grace_period_within7DaysOfExpiry() {
        let yesterday = Date().addingTimeInterval(-60 * 60 * 24)
        let s = SubscriptionStatus(tier: .proMonthly, expiresAt: yesterday)
        XCTAssertTrue(s.isInGracePeriod())
    }

    func test_grace_period_falseAfter7Days() {
        let longAgo = Date().addingTimeInterval(-60 * 60 * 24 * 8)
        let s = SubscriptionStatus(tier: .proMonthly, expiresAt: longAgo)
        XCTAssertFalse(s.isInGracePeriod())
    }

    func test_tierLimits() {
        XCTAssertEqual(TierLimits.limits(for: .free).maxItems, 50)
        XCTAssertFalse(TierLimits.limits(for: .free).cloudSync)
        XCTAssertTrue(TierLimits.limits(for: .proAnnual).cloudSync)
    }
}
