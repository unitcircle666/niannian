import XCTest
@testable import Niannian

// NOTE: Apple's Calendar(identifier: .chinese) uses its own internal year numbering
// that does NOT equal the Gregorian year. The mapping (verified against CNY dates):
//   Apple internal year 40 = 壬寅 2022/2023 (CNY 2023 = 2023-01-22)
//   Apple internal year 41 = 癸卯 2023/2024 (CNY 2024 = 2024-02-10)
//   Apple internal year 42 = 甲辰 2024/2025 (CNY 2025 = 2025-01-29)
//   Apple internal year 43 = 乙巳 2025/2026 (CNY 2026 = 2026-02-17)
// Round-trip fidelity is guaranteed by Apple only for ~1984–2043 (60-year cycle window).

final class LunarConverterTests: XCTestCase {
    let converter = LunarConverter()

    // MARK: - Category A: Anchored tests (6 cases)

    /// 农历 乙巳年 正月初一 (Apple internal year 43) → 公历 2026-02-17
    func test_chineseNewYear_2026_is_2026_02_17() {
        let gregorian = converter.toGregorian(year: 43, month: 1, day: 1, isLeapMonth: false)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: gregorian)
        XCTAssertEqual(comps.year, 2026)
        XCTAssertEqual(comps.month, 2)
        XCTAssertEqual(comps.day, 17)
    }

    /// 农历 癸卯年 正月初一 (Apple internal year 41) → 公历 2024-02-10
    func test_chineseNewYear_2024_is_2024_02_10() {
        let gregorian = converter.toGregorian(year: 41, month: 1, day: 1, isLeapMonth: false)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: gregorian)
        XCTAssertEqual(comps.year, 2024)
        XCTAssertEqual(comps.month, 2)
        XCTAssertEqual(comps.day, 10)
    }

    /// 农历 甲辰年 正月初一 (Apple internal year 42) → 公历 2025-01-29
    func test_chineseNewYear_2025_is_2025_01_29() {
        let gregorian = converter.toGregorian(year: 42, month: 1, day: 1, isLeapMonth: false)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: gregorian)
        XCTAssertEqual(comps.year, 2025)
        XCTAssertEqual(comps.month, 1)
        XCTAssertEqual(comps.day, 29)
    }

    /// 农历 壬寅年 闰二月 初一 (Apple internal year 40) → 公历 2023-03-22
    /// Verify: construct leap month → toGregorian → read back → isLeapMonth == true, month == 2
    func test_leapMonth_2023_has_leapMonth2() {
        let gregorian = converter.toGregorian(year: 40, month: 2, day: 1, isLeapMonth: true)
        let gcComps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: gregorian)
        XCTAssertEqual(gcComps.year, 2023)
        XCTAssertEqual(gcComps.month, 3)
        XCTAssertEqual(gcComps.day, 22)

        // Round-trip: toLunar should recover isLeapMonth=true, month=2
        let back = converter.toLunar(gregorian)
        XCTAssertTrue(back.isLeapMonth, "Expected isLeapMonth == true for 2023-03-22")
        XCTAssertEqual(back.month, 2)
    }

    /// 农历 乙巳年 腊月三十 (Apple internal year 43) → 公历 2027-02-06
    func test_lunar_dec30_2026_isGregorian_2027_02_06() {
        let gregorian = converter.toGregorian(year: 43, month: 12, day: 30, isLeapMonth: false)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: gregorian)
        XCTAssertEqual(comps.year, 2027)
        XCTAssertEqual(comps.month, 2)
        XCTAssertEqual(comps.day, 6)
    }

    /// 公历 2025-12-31 → 农历：年份为 Apple 内部年 42（乙巳年，尚未到 CNY 2026），
    /// 月份为 11 月，isLeapMonth = false。仅断言不崩溃且字段合理。
    func test_year_boundary_2025_dec31_gregorian_to_lunar() {
        let date = makeDate(2025, 12, 31)
        let lunar = converter.toLunar(date)
        // 2025-12-31 falls before CNY 2026 (2026-02-17), so still in year 42
        XCTAssertEqual(lunar.year, 42)
        XCTAssertEqual(lunar.month, 11)
        XCTAssertFalse(lunar.isLeapMonth)
        XCTAssertGreaterThan(lunar.day, 0)
    }

    // MARK: - Category B: Round-trip tests (25+ cases)

    /// 对 1984–2043 范围内每隔 3 年的 6 月 15 日进行公历→农历→公历 round-trip（20 次迭代）。
    /// Apple 的 Calendar(.chinese) 在此窗口内保证年序号不折返，round-trip 精确。
    func test_roundTrip_jun15_acrossCentury() {
        let gcal = Calendar(identifier: .gregorian)
        for gregYear in stride(from: 1984, through: 2043, by: 3) {
            let date = makeDate(gregYear, 6, 15)
            let lunar = converter.toLunar(date)
            let back = converter.toGregorian(year: lunar.year, month: lunar.month, day: lunar.day, isLeapMonth: lunar.isLeapMonth)
            let backComps = gcal.dateComponents([.year, .month, .day], from: back)
            XCTAssertEqual(backComps.year, gregYear, "Round-trip year mismatch for \(gregYear)-06-15")
            XCTAssertEqual(backComps.month, 6, "Round-trip month mismatch for \(gregYear)-06-15")
            XCTAssertEqual(backComps.day, 15, "Round-trip day mismatch for \(gregYear)-06-15")
        }
    }

    /// 公历 2024-02-29（闰年二月二十九）round-trip
    func test_roundTrip_leapYear_feb29_2024() {
        let date = makeDate(2024, 2, 29)
        let lunar = converter.toLunar(date)
        let back = converter.toGregorian(year: lunar.year, month: lunar.month, day: lunar.day, isLeapMonth: lunar.isLeapMonth)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: back)
        XCTAssertEqual(comps.year, 2024)
        XCTAssertEqual(comps.month, 2)
        XCTAssertEqual(comps.day, 29)
    }

    /// 公历 2000-01-01 round-trip
    func test_roundTrip_yearStart_jan01_2000() {
        let date = makeDate(2000, 1, 1)
        let lunar = converter.toLunar(date)
        let back = converter.toGregorian(year: lunar.year, month: lunar.month, day: lunar.day, isLeapMonth: lunar.isLeapMonth)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: back)
        XCTAssertEqual(comps.year, 2000)
        XCTAssertEqual(comps.month, 1)
        XCTAssertEqual(comps.day, 1)
    }

    /// 公历 2043-12-31（有效窗口末端）round-trip
    func test_roundTrip_yearEnd_dec31_2043() {
        let date = makeDate(2043, 12, 31)
        let lunar = converter.toLunar(date)
        let back = converter.toGregorian(year: lunar.year, month: lunar.month, day: lunar.day, isLeapMonth: lunar.isLeapMonth)
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: back)
        XCTAssertEqual(comps.year, 2043)
        XCTAssertEqual(comps.month, 12)
        XCTAssertEqual(comps.day, 31)
    }

    /// 2043-12-31 和 2043-12-30 都在窗口内，确保两者均可 round-trip 且不崩溃
    func test_roundTrip_centuryBoundary_windowEnd() {
        let gcal = Calendar(identifier: .gregorian)
        for (y, m, d) in [(2043, 12, 30), (2043, 12, 31)] {
            let date = makeDate(y, m, d)
            let lunar = converter.toLunar(date)
            let back = converter.toGregorian(year: lunar.year, month: lunar.month, day: lunar.day, isLeapMonth: lunar.isLeapMonth)
            let comps = gcal.dateComponents([.year, .month, .day], from: back)
            XCTAssertEqual(comps.year, y, "year mismatch for \(y)-\(m)-\(d)")
            XCTAssertEqual(comps.month, m, "month mismatch for \(y)-\(m)-\(d)")
            XCTAssertEqual(comps.day, d, "day mismatch for \(y)-\(m)-\(d)")
        }
    }

    // MARK: - Helpers

    private func makeDate(_ y: Int, _ m: Int, _ d: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d))!
    }
}
