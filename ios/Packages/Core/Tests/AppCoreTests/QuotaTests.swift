import XCTest
@testable import AppCore

final class QuotaTests: XCTestCase {
    func test_free_blocksAt50() {
        XCTAssertTrue(Quota.canAddItem(currentCount: 49, tier: .free))
        XCTAssertFalse(Quota.canAddItem(currentCount: 50, tier: .free))
    }

    func test_pro_isUnlimited() {
        XCTAssertTrue(Quota.canAddItem(currentCount: 999_999, tier: .proAnnual))
        XCTAssertNil(Quota.remainingItems(currentCount: 0, tier: .proAnnual))
    }

    func test_remainingItems_free() {
        XCTAssertEqual(Quota.remainingItems(currentCount: 47, tier: .free), 3)
    }

    func test_isApproachingLimit_withinFiveOfCap() {
        XCTAssertFalse(Quota.isApproachingLimit(currentCount: 44, tier: .free))
        XCTAssertTrue(Quota.isApproachingLimit(currentCount: 45, tier: .free))
        XCTAssertTrue(Quota.isApproachingLimit(currentCount: 49, tier: .free))
        XCTAssertFalse(Quota.isApproachingLimit(currentCount: 50, tier: .free)) // at cap, not approaching
        XCTAssertFalse(Quota.isApproachingLimit(currentCount: 0, tier: .proLifetime))
    }
}
