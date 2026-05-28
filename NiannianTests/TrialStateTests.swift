import XCTest
@testable import Niannian

final class TrialStateTests: XCTestCase {
    func test_remainingDays_freshInstall_isFullTrial() {
        let key = "test.firstLaunch.\(UUID())"
        KeychainHelper.delete(key: key)
        let state = TrialState(firstLaunchKey: key, trialDays: 7)
        XCTAssertEqual(state.remainingDays(now: Date()), 7)
        KeychainHelper.delete(key: key)
    }

    func test_remainingDays_threeDaysAgo_isFour() {
        let key = "test.firstLaunch.\(UUID())"
        let threeDaysAgo = Date().addingTimeInterval(-3 * 86400)
        KeychainHelper.save(key: key, value: ISO8601DateFormatter().string(from: threeDaysAgo))
        let state = TrialState(firstLaunchKey: key, trialDays: 7)
        XCTAssertEqual(state.remainingDays(now: Date()), 4)
        KeychainHelper.delete(key: key)
    }

    func test_remainingDays_expired_isZero() {
        let key = "test.firstLaunch.\(UUID())"
        let oldDate = Date().addingTimeInterval(-30 * 86400)
        KeychainHelper.save(key: key, value: ISO8601DateFormatter().string(from: oldDate))
        let state = TrialState(firstLaunchKey: key, trialDays: 7)
        XCTAssertEqual(state.remainingDays(now: Date()), 0)
        KeychainHelper.delete(key: key)
    }
}
