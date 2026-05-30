import XCTest
import SwiftData
@testable import Niannian

/// 测试 ComposeViewModel 的新建、编辑、category 持久化与删除逻辑。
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

    /// 空标题不允许保存。
    func test_save_emptyTitle_throws() {
        vm.title = ""
        XCTAssertThrowsError(try vm.save())
    }

    /// 纯空白标题也不允许保存。
    func test_save_whitespaceOnlyTitle_throws() {
        vm.title = "   \n\t  "
        XCTAssertThrowsError(try vm.save())
    }

    /// 有效一次性任务保存落库。
    func test_save_validOnce_persists() throws {
        vm.title = "买礼物"
        vm.type = .once
        vm.dueDate = Date()
        try vm.save()
        XCTAssertEqual(try repo.all().count, 1)
        XCTAssertEqual(try repo.all().first?.title, "买礼物")
    }

    /// 超出30字的标题截断到30。
    func test_save_titleOver30Chars_truncatesTo30() throws {
        vm.title = String(repeating: "a", count: 50)
        vm.type = .once
        vm.dueDate = Date()
        try vm.save()
        XCTAssertEqual(try repo.all().first?.title.count, 30)
    }

    /// 农历纪念日的 calendarKind 落库。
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

    /// 纪念日保存 category。
    func test_save_anniversary_persistsCategory() throws {
        vm.title = "妈妈生日"
        vm.type = .anniversary
        vm.category = .birthday
        vm.dueDate = Date()
        try vm.save()
        XCTAssertEqual(try repo.all().first?.category, .birthday)
    }

    /// once 类型强制 category=other（即便 UI 设过）。
    func test_save_once_forcesCategoryOther() throws {
        vm.title = "X"
        vm.type = .once
        vm.category = .wedding
        vm.dueDate = Date()
        try vm.save()
        XCTAssertEqual(try repo.all().first?.category, .other)
    }

    /// 编辑模式：预填既有值，保存为更新而非新增。
    func test_edit_updatesInPlace() throws {
        let r = try repo.create(title: "旧", type: .once, dueDate: Date(), calendarKind: .gregorian, notifyAdvanceDays: 0)
        let editVm = ComposeViewModel(repo: repo, editing: r)
        XCTAssertEqual(editVm.title, "旧")
        editVm.title = "新"
        try editVm.save()
        XCTAssertEqual(try repo.all().count, 1)
        XCTAssertEqual(try repo.all().first?.title, "新")
    }

    /// 编辑模式 delete 移除该条。
    func test_edit_delete_removes() throws {
        let r = try repo.create(title: "X", type: .once, dueDate: Date(), calendarKind: .gregorian, notifyAdvanceDays: 0)
        let editVm = ComposeViewModel(repo: repo, editing: r)
        try editVm.delete()
        XCTAssertEqual(try repo.all().count, 0)
    }
}
