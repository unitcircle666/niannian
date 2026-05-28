import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class BackupImporterTests: XCTestCase {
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
