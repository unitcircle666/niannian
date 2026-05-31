import XCTest
@testable import Niannian

/// AppLanguage 代码映射、中文判定及农历风格判定的单元测试。
final class AppLanguageTests: XCTestCase {
    func test_code_mapping() {
        XCTAssertNil(AppLanguage.system.code)
        XCTAssertEqual(AppLanguage.zhHans.code, "zh-Hans")
        XCTAssertEqual(AppLanguage.en.code, "en")
    }

    func test_isChinese_explicitLanguages_ignoreSystem() {
        XCTAssertTrue(AppLanguage.isChinese(.zhHans, systemPreferred: ["en"]))
        XCTAssertFalse(AppLanguage.isChinese(.en, systemPreferred: ["zh-Hans"]))
    }

    func test_isChinese_system_followsPreferred() {
        XCTAssertTrue(AppLanguage.isChinese(.system, systemPreferred: ["zh-Hans", "en"]))
        XCTAssertTrue(AppLanguage.isChinese(.system, systemPreferred: ["zh-Hant-TW"]))
        XCTAssertFalse(AppLanguage.isChinese(.system, systemPreferred: ["en-US"]))
        XCTAssertFalse(AppLanguage.isChinese(.system, systemPreferred: []))
    }

    func test_allCases_order() {
        XCTAssertEqual(AppLanguage.allCases, [.system, .zhHans, .zhHant, .en, .ja, .ko, .de, .fr, .es])
    }

    func test_isChinese_traditionalChinese_isTrue() {
        XCTAssertTrue(AppLanguage.isChinese(.zhHant, systemPreferred: ["en"]))
    }

    func test_newLanguages_haveCodes() {
        XCTAssertEqual(AppLanguage.ja.code, "ja")
        XCTAssertEqual(AppLanguage.ko.code, "ko")
        XCTAssertEqual(AppLanguage.zhHant.code, "zh-Hant")
        XCTAssertEqual(AppLanguage.de.code, "de")
        XCTAssertEqual(AppLanguage.fr.code, "fr")
        XCTAssertEqual(AppLanguage.es.code, "es")
    }

    // MARK: - 农历风格判定

    func test_lunarStyle_chinese_isZh() {
        XCTAssertEqual(AppLanguage.lunarStyle(.zhHans), .zh)
        XCTAssertEqual(AppLanguage.lunarStyle(.zhHant), .zh)
    }

    func test_lunarStyle_korean_isKo() {
        XCTAssertEqual(AppLanguage.lunarStyle(.ko), .ko)
    }

    func test_lunarStyle_western_isNil() {
        XCTAssertNil(AppLanguage.lunarStyle(.en))
        XCTAssertNil(AppLanguage.lunarStyle(.ja))
        XCTAssertNil(AppLanguage.lunarStyle(.de))
        XCTAssertNil(AppLanguage.lunarStyle(.fr))
        XCTAssertNil(AppLanguage.lunarStyle(.es))
    }

    func test_lunarStyle_system_followsPreferred() {
        XCTAssertEqual(AppLanguage.lunarStyle(.system, systemPreferred: ["zh-Hans", "en"]), .zh)
        XCTAssertEqual(AppLanguage.lunarStyle(.system, systemPreferred: ["ko-KR"]), .ko)
        XCTAssertNil(AppLanguage.lunarStyle(.system, systemPreferred: ["en-US"]))
        XCTAssertNil(AppLanguage.lunarStyle(.system, systemPreferred: []))
    }

    func test_usesLunar_matchesStyle() {
        XCTAssertTrue(AppLanguage.usesLunar(.zhHant))
        XCTAssertTrue(AppLanguage.usesLunar(.ko))
        XCTAssertFalse(AppLanguage.usesLunar(.fr))
        XCTAssertFalse(AppLanguage.usesLunar(.ja))
    }
}
