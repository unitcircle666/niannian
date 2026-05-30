import XCTest
@testable import Niannian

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
}
