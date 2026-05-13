import XCTest
@testable import AppCore
@testable import AppServices

final class RecordingAnalyticsTests: XCTestCase {
    func test_track_recordsEventsInOrder() {
        let analytics = RecordingAnalyticsService()
        analytics.track(.appOpened)
        analytics.track(.searchPerformed(queryLength: 5, resultCount: 3, latencyMs: 80))
        XCTAssertEqual(analytics.recorded.count, 2)
        XCTAssertEqual(analytics.recorded.first, .appOpened)
    }

    func test_userIdAndProperties() {
        let analytics = RecordingAnalyticsService()
        analytics.setUserId("u1")
        analytics.setUserProperty("pro_annual", forKey: .subscriptionTier)
        XCTAssertEqual(analytics.currentUserId, "u1")
        XCTAssertEqual(analytics.properties[.subscriptionTier], "pro_annual")

        analytics.setUserId(nil)
        analytics.setUserProperty(nil, forKey: .subscriptionTier)
        XCTAssertNil(analytics.currentUserId)
        XCTAssertNil(analytics.properties[.subscriptionTier])
    }
}
