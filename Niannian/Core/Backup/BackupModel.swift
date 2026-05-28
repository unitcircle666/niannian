import Foundation

struct BackupReminderDTO: Codable {
    let id: UUID
    let title: String
    let type: String            // ReminderType.rawValue
    let dueDate: Date
    let calendarKind: String    // CalendarKind.rawValue
    let notifyAdvanceDays: Int
    let createdAt: Date
}
// 注意：无 completedAt — 完成即销毁，数据库永远只存未完成的。

struct BackupPayload: Codable {
    let schemaVersion: Int      // 1
    let exportedAt: Date
    let reminders: [BackupReminderDTO]
}
