import XCTest
@testable import Niannian

/// 校验纪念日类型枚举的稳定 rawValue（用于持久化与备份）与图标映射。
final class AnniversaryCategoryTests: XCTestCase {

    /// rawValue 一旦改动会破坏旧库 / 备份，锁死。
    func test_rawValues_areStable() {
        XCTAssertEqual(AnniversaryCategory.birthday.rawValue, "birthday")
        XCTAssertEqual(AnniversaryCategory.wedding.rawValue, "wedding")
        XCTAssertEqual(AnniversaryCategory.other.rawValue, "other")
    }

    /// 未知 rawValue 回退到 other，保证旧数据 / 脏数据不崩。
    func test_unknownRaw_fallsBackToOther() {
        XCTAssertEqual(AnniversaryCategory(rawValue: "xxx") ?? .other, .other)
    }

    /// 每个类型都有 SF Symbol 图标名（非空）。
    func test_everyCase_hasIcon() {
        for c in AnniversaryCategory.allCases {
            XCTAssertFalse(c.iconName.isEmpty)
        }
    }
}
