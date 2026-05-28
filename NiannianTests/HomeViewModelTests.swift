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
        vm.reload(reminders: try repo.all())
        XCTAssertEqual(vm.grouped[.today]?.count, 1)
    }

    func test_tomorrowReminder_groupedInTomorrow() throws {
        _ = try repo.create(title: "X", type: .once, dueDate: makeDate(2026, 5, 29, 10, 0),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        vm.reload(reminders: try repo.all())
        XCTAssertEqual(vm.grouped[.tomorrow]?.count, 1)
    }

    func test_completion_deletesPermanently() throws {
        let r = try repo.create(title: "X", type: .once, dueDate: now,
                                 calendarKind: .gregorian, notifyAdvanceDays: 0)
        try vm.complete(r)
        vm.reload(reminders: try repo.all())
        XCTAssertEqual(try repo.all().count, 0)
        // No `grouped[.done]` — there is no done section
    }

    func test_emptyRepo_groupedIsEmpty() throws {
        vm.reload(reminders: try repo.all())
        XCTAssertTrue(vm.grouped.values.allSatisfy { $0.isEmpty })
    }

    private func makeDate(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
}
