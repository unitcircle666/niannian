import XCTest
@testable import Niannian

/// 校验动作->caf 文件名映射稳定，且对应文件在 bundle 内存在。
final class AppSoundTests: XCTestCase {

    /// 验证每个 AppSound case 映射到预期的 caf 文件名。
    func test_fileNameMapping() {
        XCTAssertEqual(AppSound.complete.fileName, "ding")
        XCTAssertEqual(AppSound.create.fileName, "piano")
        XCTAssertEqual(AppSound.delete.fileName, "drop")
        XCTAssertEqual(AppSound.anniversary.fileName, "bell")
        XCTAssertEqual(AppSound.unlock.fileName, "celebrate")
    }

    /// 每个映射的 caf 都真实打包进 main bundle（防止改名漏带资源）。
    func test_everySound_resourceExists() {
        for s in AppSound.allCases {
            XCTAssertNotNil(Bundle.main.url(forResource: s.fileName, withExtension: "caf"),
                            "缺少音频资源 \(s.fileName).caf")
        }
    }
}
