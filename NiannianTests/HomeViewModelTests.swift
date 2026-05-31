import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class HomeViewModelTests: XCTestCase {
    var container: ModelContainer!
    var repo: ReminderRepository!
    var vm: HomeViewModel!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: Reminder.self, configurations: config)
        repo = ReminderRepository(context: container.mainContext)
        let calc = NextOccurrenceCalculator(converter: LunarConverter())
        vm = HomeViewModel(repo: repo, calculator: calc, now: { self.now })
    }

    private var now: Date { makeDate(2026, 5, 28, 10, 0) }

    func test_todayReminder_groupedInToday() throws {
        _ = try repo.create(title: "X", type: .once, dueDate: makeDate(2026, 5, 28, 15, 0),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        vm.reload(reminders: try repo.all(), advanceDays: 7)
        XCTAssertEqual(vm.grouped[.today]?.count, 1)
    }

    func test_tomorrowReminder_groupedInTomorrow() throws {
        _ = try repo.create(title: "X", type: .once, dueDate: makeDate(2026, 5, 29, 10, 0),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        vm.reload(reminders: try repo.all(), advanceDays: 7)
        XCTAssertEqual(vm.grouped[.tomorrow]?.count, 1)
    }

    func test_completion_deletesPermanently() throws {
        let r = try repo.create(title: "X", type: .once, dueDate: now,
                                 calendarKind: .gregorian, notifyAdvanceDays: 0)
        try vm.complete(r)
        vm.reload(reminders: try repo.all(), advanceDays: 7)
        XCTAssertEqual(try repo.all().count, 0)
        // No `grouped[.done]` — there is no done section
    }

    func test_emptyRepo_groupedIsEmpty() throws {
        vm.reload(reminders: try repo.all(), advanceDays: 7)
        XCTAssertTrue(vm.grouped.values.allSatisfy { $0.isEmpty })
    }

    /// 纪念日距今超过 advanceDays 时不进首页分组（首页默认不展示远期纪念日）。
    func test_anniversary_beyondAdvanceWindow_excludedFromHome() throws {
        // now = 2026-05-28；纪念日 7/1（>7 天），advanceDays=7 → 不显示
        _ = try repo.create(title: "远期", type: .anniversary, dueDate: makeDate(2025, 7, 1, 9, 0),
                            calendarKind: .gregorian, category: .other, notifyAdvanceDays: 0)
        let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                    calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        XCTAssertTrue(g.values.allSatisfy { $0.isEmpty })
    }

    /// 纪念日落在 advanceDays 窗口内时进首页（按下一次发生分组）。
    func test_anniversary_withinAdvanceWindow_shownOnHome() throws {
        // now = 2026-05-28；纪念日 5/30（2 天），advanceDays=7 → 显示
        _ = try repo.create(title: "近期", type: .anniversary, dueDate: makeDate(2025, 5, 30, 9, 0),
                            calendarKind: .gregorian, category: .birthday, notifyAdvanceDays: 0)
        let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                    calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        XCTAssertEqual(g.values.flatMap { $0 }.count, 1)
    }

    /// 一次性任务不受 advanceDays 影响（远期一次性仍显示在 upcoming）。
    func test_once_notAffectedByAdvanceWindow() throws {
        _ = try repo.create(title: "远期一次性", type: .once, dueDate: makeDate(2026, 8, 1, 9, 0),
                            calendarKind: .gregorian, notifyAdvanceDays: 0)
        let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                    calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        XCTAssertEqual(g[.upcoming]?.count, 1)
    }

    /// 一次性任务时刻已过 -> 进「已过期」分组。
    func test_once_pastTime_groupedInExpired() throws {
        _ = try repo.create(title: "迟到", type: .once, dueDate: makeDate(2026, 5, 28, 9, 0),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                    calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        XCTAssertEqual(g[.expired]?.count, 1)
        XCTAssertNil(g[.today])
    }

    /// 一次性任务今天但还没到点 -> 进「今天」，不进「已过期」。
    func test_once_todayFuture_groupedInToday() throws {
        _ = try repo.create(title: "稍后", type: .once, dueDate: makeDate(2026, 5, 28, 15, 0),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                    calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        XCTAssertEqual(g[.today]?.count, 1)
        XCTAssertNil(g[.expired])
    }

    /// 纪念日永不进「已过期」（下一次发生恒在未来）。
    func test_anniversary_neverExpired() throws {
        _ = try repo.create(title: "生日", type: .anniversary, dueDate: makeDate(2020, 5, 28, 9, 0),
                             calendarKind: .gregorian, category: .birthday, notifyAdvanceDays: 0)
        let g = HomeViewModel.group(try repo.all(), now: now, advanceDays: 7,
                                    calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        XCTAssertNil(g[.expired])
    }

    private func makeDate(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
}
