import XCTest
@testable import Niannian

final class DaysUntilTests: XCTestCase {
    func test_sameDay_returns_0() {
        let now = makeDate(2026, 5, 28, 10, 0)
        let sameDayLater = makeDate(2026, 5, 28, 23, 0)
        XCTAssertEqual(DaysUntil.days(from: now, to: sameDayLater), 0)
    }

    func test_tomorrow_returns_1() {
        let now = makeDate(2026, 5, 28, 10, 0)
        let tmrw = makeDate(2026, 5, 29, 8, 0)
        XCTAssertEqual(DaysUntil.days(from: now, to: tmrw), 1)
    }

    func test_fiveDays_returns_5_crossingMonthBoundary() {
        let now = makeDate(2026, 5, 28, 23, 59)
        let target = makeDate(2026, 6, 2, 0, 1)
        XCTAssertEqual(DaysUntil.days(from: now, to: target), 5)
    }

    func test_pastDate_returns_negative() {
        let now = makeDate(2026, 5, 28, 10, 0)
        let yesterday = makeDate(2026, 5, 27, 8, 0)
        XCTAssertEqual(DaysUntil.days(from: now, to: yesterday), -1)
    }

    private func makeDate(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
}
