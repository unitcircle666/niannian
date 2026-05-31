import XCTest
@testable import Niannian

/// 验证崩溃上报门控真值表：仅「已同意且开关开」才允许初始化。
final class CrashReporterGateTests: XCTestCase {
    func test_shouldBoot_onlyWhen_consentedAndEnabled() {
        XCTAssertTrue(CrashReporterGate.shouldBoot(consented: true, enabled: true))
        XCTAssertFalse(CrashReporterGate.shouldBoot(consented: true, enabled: false))
        XCTAssertFalse(CrashReporterGate.shouldBoot(consented: false, enabled: true))
        XCTAssertFalse(CrashReporterGate.shouldBoot(consented: false, enabled: false))
    }
}
