import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class ReminderRepositoryTests: XCTestCase {
    var container: ModelContainer!
    var repo: ReminderRepository!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: Reminder.self, configurations: config)
        repo = ReminderRepository(context: container.mainContext)
    }

    func test_createReminder_persists() throws {
        let r = try repo.create(
            title: "买礼物",
            type: .once,
            dueDate: Date(),
            calendarKind: .gregorian,
            notifyAdvanceDays: 0
        )
        XCTAssertEqual(r.title, "买礼物")
        let all = try repo.all()
        XCTAssertEqual(all.count, 1)
    }

    func test_delete_removesPermanently() throws {
        let r = try repo.create(
            title: "X",
            type: .once,
            dueDate: Date(),
            calendarKind: .gregorian,
            notifyAdvanceDays: 0
        )
        try repo.delete(r)
        XCTAssertEqual(try repo.all().count, 0)
    }

    func test_update_persists() throws {
        let r = try repo.create(
            title: "X",
            type: .once,
            dueDate: Date(),
            calendarKind: .gregorian,
            notifyAdvanceDays: 0
        )
        try repo.update(r) { r in r.title = "Y" }
        XCTAssertEqual(r.title, "Y")
    }

    func test_all_sortedByDueDateAscending() throws {
        let now = Date()
        _ = try repo.create(title: "later", type: .once, dueDate: now.addingTimeInterval(7200),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        _ = try repo.create(title: "sooner", type: .once, dueDate: now.addingTimeInterval(3600),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        let sorted = try repo.all()
        XCTAssertEqual(sorted[0].title, "sooner")
        XCTAssertEqual(sorted[1].title, "later")
    }

    /// 创建纪念日时 category 落库；默认 other。
    func test_create_persistsCategory() throws {
        let r = try repo.create(title: "妈妈生日", type: .anniversary, dueDate: Date(),
                                calendarKind: .lunar, category: .birthday, notifyAdvanceDays: 0)
        XCTAssertEqual(r.category, .birthday)
        XCTAssertEqual(try repo.all().first?.category, .birthday)
    }

    /// 不传 category 时默认 other（向后兼容旧调用）。
    func test_create_defaultCategoryIsOther() throws {
        let r = try repo.create(title: "X", type: .once, dueDate: Date(),
                                calendarKind: .gregorian, notifyAdvanceDays: 0)
        XCTAssertEqual(r.category, .other)
    }
}
