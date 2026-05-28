import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class ComposeViewModelTests: XCTestCase {
    var container: ModelContainer!
    var repo: ReminderRepository!
    var vm: ComposeViewModel!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(for: Reminder.self, configurations: config)
        repo = ReminderRepository(context: container.mainContext)
        vm = ComposeViewModel(repo: repo)
    }

    func test_save_emptyTitle_throws() {
        vm.title = ""
        XCTAssertThrowsError(try vm.save())
    }

    func test_save_whitespaceOnlyTitle_throws() {
        vm.title = "   \n\t  "
        XCTAssertThrowsError(try vm.save())
    }

    func test_save_validOnce_persists() throws {
        vm.title = "买礼物"
        vm.type = .once
        vm.dueDate = Date()
        try vm.save()
        XCTAssertEqual(try repo.all().count, 1)
        XCTAssertEqual(try repo.all().first?.title, "买礼物")
    }

    func test_save_titleOver30Chars_truncatesTo30() throws {
        vm.title = String(repeating: "a", count: 50)
        vm.type = .once
        vm.dueDate = Date()
        try vm.save()
        XCTAssertEqual(try repo.all().first?.title.count, 30)
    }

    func test_save_anniversary_lunar_persistsCalendarKind() throws {
        vm.title = "妈妈生日"
        vm.type = .anniversary
        vm.calendarKind = .lunar
        vm.dueDate = Date()
        try vm.save()
        let saved = try repo.all().first
        XCTAssertEqual(saved?.type, .anniversary)
        XCTAssertEqual(saved?.calendarKind, .lunar)
    }

    func test_save_anniversary_advanceDays_persists() throws {
        vm.title = "妈妈生日"
        vm.type = .anniversary
        vm.calendarKind = .gregorian
        vm.dueDate = Date()
        vm.notifyAdvanceDays = 3
        try vm.save()
        XCTAssertEqual(try repo.all().first?.notifyAdvanceDays, 3)
    }

    func test_save_once_doesNotPersistAdvanceDays() throws {
        // Once 类型不应保存 advance days（只有 anniversary 有意义）
        vm.title = "X"
        vm.type = .once
        vm.dueDate = Date()
        vm.notifyAdvanceDays = 3  // 即使设了
        try vm.save()
        XCTAssertEqual(try repo.all().first?.notifyAdvanceDays, 0)
    }
}
