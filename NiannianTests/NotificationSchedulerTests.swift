import XCTest
@testable import Niannian

/// 校验纪念日提前提醒触发日期的计算（纯函数，与系统通知无关）。
@MainActor
final class NotificationSchedulerTests: XCTestCase {

    /// 创建指定日期（公历，时间固定 09:00）。
    private func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: day, hour: 9))!
    }

    /// advanceDays=0 不产生任何提前提醒。
    func test_advance_zero_returnsEmpty() {
        XCTAssertTrue(NotificationScheduler.advanceDates(next: d(2026, 6, 10), advanceDays: 0, now: d(2026, 6, 1)).isEmpty)
    }

    /// advanceDays=7 产生一条，日期为 next 前 7 天（6 月 3 日）。
    func test_advance_seven_singleDateSevenDaysBefore() {
        let r = NotificationScheduler.advanceDates(next: d(2026, 6, 10), advanceDays: 7, now: d(2026, 6, 1))
        XCTAssertEqual(r.count, 1)
        XCTAssertEqual(Calendar(identifier: .gregorian).component(.day, from: r[0]), 3)
    }

    /// 提前点早于 now 时过滤，不排已过期的通知。
    func test_advance_pastDate_filteredOut() {
        // next=6月2日，提前7天=5月26日 < now(6月1日) → 过滤掉
        let r = NotificationScheduler.advanceDates(next: d(2026, 6, 2), advanceDays: 7, now: d(2026, 6, 1))
        XCTAssertTrue(r.isEmpty)
    }

    /// advanceDays>=30 产生 30 条（到期前 30 天每天一条）。
    func test_advance_thirty_dailyUpToThirty() {
        let r = NotificationScheduler.advanceDates(next: d(2026, 7, 10), advanceDays: 30, now: d(2026, 6, 1))
        XCTAssertEqual(r.count, 30)
    }
}
