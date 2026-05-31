import XCTest
@testable import Niannian

/// LunarFormatter：农历日期 → 本地化串。确定性手工映射，钉死各语言输出。
final class LunarFormatterTests: XCTestCase {
    let f = LunarFormatter()

    func test_zh_basicDate() {
        let l = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: false)
        XCTAssertEqual(f.string(for: l, language: .zhHans), "六月初四")
        XCTAssertEqual(f.string(for: l, language: .zhHant), "六月初四")
    }

    func test_zh_leapMonth_prefixed() {
        let l = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: true)
        XCTAssertEqual(f.string(for: l, language: .zhHans), "闰六月初四")
    }

    func test_zh_dayBoundaries() {
        func day(_ d: Int) -> String? {
            f.string(for: LunarDate(year: 2025, month: 1, day: d, isLeapMonth: false), language: .zhHans)
        }
        XCTAssertEqual(day(1),  "正月初一")
        XCTAssertEqual(day(9),  "正月初九")
        XCTAssertEqual(day(10), "正月初十")
        XCTAssertEqual(day(11), "正月十一")
        XCTAssertEqual(day(19), "正月十九")
        XCTAssertEqual(day(20), "正月二十")
        XCTAssertEqual(day(21), "正月廿一")
        XCTAssertEqual(day(29), "正月廿九")
        XCTAssertEqual(day(30), "正月三十")
    }

    func test_zh_monthBoundaries() {
        func month(_ m: Int) -> String? {
            f.string(for: LunarDate(year: 2025, month: m, day: 1, isLeapMonth: false), language: .zhHans)
        }
        XCTAssertEqual(month(1),  "正月初一")
        XCTAssertEqual(month(10), "十月初一")
        XCTAssertEqual(month(11), "冬月初一")
        XCTAssertEqual(month(12), "腊月初一")
    }

    func test_ko_basicAndLeap() {
        let l = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: false)
        XCTAssertEqual(f.string(for: l, language: .ko), "음력 6월 4일")
        let leap = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: true)
        XCTAssertEqual(f.string(for: leap, language: .ko), "음력 윤6월 4일")
    }

    func test_unsupportedLanguage_returnsNil() {
        let l = LunarDate(year: 2025, month: 6, day: 4, isLeapMonth: false)
        XCTAssertNil(f.string(for: l, language: .en))
        XCTAssertNil(f.string(for: l, language: .ja))
        XCTAssertNil(f.string(for: l, language: .fr))
    }
}
