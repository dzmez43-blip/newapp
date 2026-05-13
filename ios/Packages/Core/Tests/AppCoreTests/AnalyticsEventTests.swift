import XCTest
@testable import AppCore

final class AnalyticsEventTests: XCTestCase {
    func test_eventNamesAreSnakeCaseAndShort() {
        let names: [String] = [
            AnalyticsEvent.appOpened.name,
            AnalyticsEvent.itemCaptured(kind: .image, source: .tiktok).name,
            AnalyticsEvent.searchPerformed(queryLength: 5, resultCount: 10, latencyMs: 120).name,
            AnalyticsEvent.purchaseCompleted(productId: "pro_annual").name,
        ]
        for name in names {
            XCTAssertLessThanOrEqual(name.count, 40, "Firebase analytics caps event names at 40 chars")
            XCTAssertFalse(name.contains(" "))
            XCTAssertEqual(name, name.lowercased())
        }
    }

    func test_parameters_carryStructuredValues() {
        let event = AnalyticsEvent.searchPerformed(queryLength: 5, resultCount: 10, latencyMs: 120)
        let params = event.parameters
        XCTAssertEqual(params["query_length"] as? Int, 5)
        XCTAssertEqual(params["result_count"] as? Int, 10)
        XCTAssertEqual(params["latency_ms"] as? Int, 120)
    }

    func test_parameters_emptyForLifecycleEvents() {
        XCTAssertTrue(AnalyticsEvent.appOpened.parameters.isEmpty)
        XCTAssertTrue(AnalyticsEvent.signedOut.parameters.isEmpty)
    }
}
