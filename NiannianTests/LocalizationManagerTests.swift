import XCTest
@testable import Niannian

/// 验证应用内语言切换真的改变 `loc()` 解析出的字符串——
/// 这是「点击切换后界面语言要变」能成立的核心机制（覆盖全部 loc() 调用站点）。
@MainActor
final class LocalizationManagerTests: XCTestCase {
    /// 还原为跟随系统，避免污染同进程内其它测试与测试宿主的持久化设置。
    override func tearDown() {
        LocalizationManager.shared.language = .system
        super.tearDown()
    }

    func test_loc_followsSelectedLanguage() {
        LocalizationManager.shared.language = .en
        XCTAssertEqual(loc("settings_language"), "Language")
        XCTAssertEqual(loc("settings_title"), "Settings")

        LocalizationManager.shared.language = .zhHans
        XCTAssertEqual(loc("settings_language"), "语言")
        XCTAssertEqual(loc("settings_title"), "设置")
    }

    func test_loc_resolvesNewLanguages() {
        LocalizationManager.shared.language = .ja
        XCTAssertEqual(loc("settings_title"), "設定")
        LocalizationManager.shared.language = .de
        XCTAssertEqual(loc("settings_title"), "Einstellungen")
        LocalizationManager.shared.language = .zhHant
        XCTAssertEqual(loc("settings_title"), "設定")
    }

    func test_locale_matchesLanguage() {
        LocalizationManager.shared.language = .en
        XCTAssertEqual(LocalizationManager.shared.locale.identifier, "en")
        LocalizationManager.shared.language = .zhHans
        XCTAssertEqual(LocalizationManager.shared.locale.identifier, "zh-Hans")
    }
}
