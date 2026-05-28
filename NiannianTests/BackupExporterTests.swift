import XCTest
import SwiftData
@testable import Niannian

@MainActor
final class BackupExporterTests: XCTestCase {
    func test_export_emptyRepo_emitsEmptyPayload() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        let exporter = BackupExporter(repo: repo)
        let data = try exporter.exportToJSON()
        let payload = try JSONDecoder.niannian.decode(BackupPayload.self, from: data)
        XCTAssertEqual(payload.schemaVersion, 1)
        XCTAssertEqual(payload.reminders.count, 0)
    }

    func test_export_oneReminder_roundTrips() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        _ = try repo.create(title: "X", type: .once, dueDate: Date(),
                             calendarKind: .gregorian, notifyAdvanceDays: 0)
        let exporter = BackupExporter(repo: repo)
        let data = try exporter.exportToJSON()
        let payload = try JSONDecoder.niannian.decode(BackupPayload.self, from: data)
        XCTAssertEqual(payload.reminders.count, 1)
        XCTAssertEqual(payload.reminders[0].title, "X")
    }

    func test_export_anniversaryLunar_preservesFields() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Reminder.self, configurations: config)
        let repo = ReminderRepository(context: container.mainContext)
        _ = try repo.create(title: "妈生", type: .anniversary, dueDate: Date(),
                             calendarKind: .lunar, notifyAdvanceDays: 3)
        let exporter = BackupExporter(repo: repo)
        let data = try exporter.exportToJSON()
        let payload = try JSONDecoder.niannian.decode(BackupPayload.self, from: data)
        let r = payload.reminders[0]
        XCTAssertEqual(r.type, "anniversary")
        XCTAssertEqual(r.calendarKind, "lunar")
        XCTAssertEqual(r.notifyAdvanceDays, 3)
    }
}
