import XCTest
@testable import Niannian

final class NextOccurrenceCalculatorTests: XCTestCase {
    let calc = NextOccurrenceCalculator(converter: LunarConverter())

    func test_once_returns_dueDate_unchanged() {
        let due = makeDate(2026, 12, 1, 9, 0)
        let reference = makeDate(2026, 1, 1)
        let next = calc.next(after: reference, dueDate: due, type: .once, calendarKind: .gregorian)
        XCTAssertEqual(next, due)
    }

    func test_gregorian_anniversary_thisYear_notPassed() {
        // 妈妈生日 公历 6-15，今天 5-1，下次发生 = 今年 6-15 9:00
        let due = makeDate(1990, 6, 15, 9, 0)
        let reference = makeDate(2026, 5, 1)
        let next = calc.next(after: reference, dueDate: due, type: .anniversary, calendarKind: .gregorian)
        XCTAssertNotNil(next)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: next!)
        XCTAssertEqual(comps.year, 2026)
        XCTAssertEqual(comps.month, 6)
        XCTAssertEqual(comps.day, 15)
    }

    func test_gregorian_anniversary_thisYear_passed_rollsToNextYear() {
        // 妈妈生日 6-15，今天 8-1，下次发生 = 明年 6-15
        let due = makeDate(1990, 6, 15, 9, 0)
        let reference = makeDate(2026, 8, 1)
        let next = calc.next(after: reference, dueDate: due, type: .anniversary, calendarKind: .gregorian)
        XCTAssertNotNil(next)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: next!)
        XCTAssertEqual(comps.year, 2027)
        XCTAssertEqual(comps.month, 6)
        XCTAssertEqual(comps.day, 15)
    }

    func test_lunar_anniversary_returnsFutureDate() {
        // 农历五月初三某年 → 下次发生应在 reference 之后
        let due = makeDate(1990, 6, 18, 9, 0)
        let reference = makeDate(2026, 5, 1)
        let next = calc.next(after: reference, dueDate: due, type: .anniversary, calendarKind: .lunar)
        XCTAssertNotNil(next)
        XCTAssertGreaterThan(next!, reference)
    }

    func test_lunar_leapMonthAnniversary_fallbackToNonLeapMonth() {
        // 2023 has 闰二月. Pick anchor in 闰二月 2023; ensure we get *some* future occurrence
        // (either next leap or fallback to regular 二月).
        let converter = LunarConverter()
        let leapDate = converter.toGregorian(year: 2023, month: 2, day: 15, isLeapMonth: true)
        let reference = makeDate(2030, 1, 1)
        let next = calc.next(after: reference, dueDate: leapDate, type: .anniversary, calendarKind: .lunar)
        XCTAssertNotNil(next)
        XCTAssertGreaterThan(next!, reference)
    }

    private func makeDate(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 9, _ min: Int = 0) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
}
