import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class BackupImporterTests: XCTestCase {
    /// zip 往返：从一个库导出 zip，导入到另一个空库，提醒应被还原。
    func test_zip_roundTrip_acrossRepos() throws {
        let srcContainer = try ModelContainer(
            for: Reminder.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let srcRepo = ReminderRepository(context: srcContainer.mainContext)
        _ = try srcRepo.create(title: "Zip往返", type: .anniversary, dueDate: Date(),
                               calendarKind: .lunar, notifyAdvanceDays: 7)
        let zip = try BackupExporter(repo: srcRepo).exportToZIP()
        XCTAssertFalse(zip.isEmpty)

        let dstContainer = try ModelContainer(
            for: Reminder.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let dstRepo = ReminderRepository(context: dstContainer.mainContext)
        let count = try BackupImporter(repo: dstRepo).importFromZIP(zip)
        XCTAssertEqual(count, 1)
        let restored = try dstRepo.all()
        XCTAssertEqual(restored.count, 1)
        XCTAssertEqual(restored.first?.title, "Zip往返")
        XCTAssertEqual(restored.first?.calendarKind, .lunar)
    }

    /// 损坏 / 非本 App 的 zip（无约定条目）应抛错而非静默成功。
    func test_zip_missingEntry_throws() throws {
        let container = try ModelContainer(
            for: Reminder.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let repo = ReminderRepository(context: container.mainContext)
        XCTAssertThrowsError(try BackupImporter(repo: repo).importFromZIP(Data("not a zip".utf8)))
    }

    func test_import_addsNewReminders() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        let payload = BackupPayload(
            schemaVersion: 1,
            exportedAt: Date(),
            reminders: [
                BackupReminderDTO(
                    id: UUID(), title: "X", type: "once", dueDate: Date(),
                    calendarKind: "gregorian", notifyAdvanceDays: 0, createdAt: Date()
                )
            ]
        )
        let data = try JSONEncoder.niannian.encode(payload)
        let importer = BackupImporter(repo: repo)
        let count = try importer.importFromJSON(data)
        XCTAssertEqual(count, 1)
        XCTAssertEqual(try repo.all().count, 1)
    }

    func test_import_duplicateId_keepsNewer() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        let existing = try repo.create(title: "Old", type: .once, dueDate: Date(),
                                        calendarKind: .gregorian, notifyAdvanceDays: 0)
        let payload = BackupPayload(
            schemaVersion: 1,
            exportedAt: Date(),
            reminders: [
                BackupReminderDTO(
                    id: existing.id, title: "New", type: "once", dueDate: Date(),
                    calendarKind: "gregorian", notifyAdvanceDays: 0,
                    createdAt: Date().addingTimeInterval(60)
                )
            ]
        )
        let data = try JSONEncoder.niannian.encode(payload)
        let importer = BackupImporter(repo: repo)
        _ = try importer.importFromJSON(data)
        XCTAssertEqual(try repo.all().first?.title, "New")
    }

    func test_import_unsupportedSchemaVersion_throws() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        let payload = BackupPayload(schemaVersion: 99, exportedAt: Date(), reminders: [])
        let data = try JSONEncoder.niannian.encode(payload)
        let importer = BackupImporter(repo: repo)
        XCTAssertThrowsError(try importer.importFromJSON(data))
    }
}
