import XCTest
@testable import Niannian

/// 验证门面：满足门控才启动，且启动只发生一次（幂等）。
/// 注入 startSentry 闭包，避免触真实 SDK。
@MainActor
final class CrashReporterTests: XCTestCase {

    func test_boot_startsOnce_whenAllowed() {
        var count = 0
        let reporter = CrashReporter(startSentry: { count += 1 })
        reporter.bootIfAllowed(consented: true, enabled: true)
        reporter.bootIfAllowed(consented: true, enabled: true)
        XCTAssertEqual(count, 1)
    }

    func test_boot_doesNotStart_whenNotConsented() {
        var count = 0
        let reporter = CrashReporter(startSentry: { count += 1 })
        reporter.bootIfAllowed(consented: false, enabled: true)
        XCTAssertEqual(count, 0)
    }

    func test_boot_doesNotStart_whenDisabled() {
        var count = 0
        let reporter = CrashReporter(startSentry: { count += 1 })
        reporter.bootIfAllowed(consented: true, enabled: false)
        XCTAssertEqual(count, 0)
    }
}
