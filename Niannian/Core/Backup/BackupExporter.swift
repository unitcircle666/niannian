import Foundation

@MainActor
struct BackupExporter {
    let repo: ReminderRepository

    func exportToJSON() throws -> Data {
        let all = try repo.all()
        let dtos = all.map { r in
            BackupReminderDTO(
                id: r.id,
                title: r.title,
                type: r.type.rawValue,
                dueDate: r.dueDate,
                calendarKind: r.calendarKind.rawValue,
                notifyAdvanceDays: r.notifyAdvanceDays,
                createdAt: r.createdAt
            )
        }
        let payload = BackupPayload(
            schemaVersion: 1,
            exportedAt: Date(),
            reminders: dtos
        )
        return try JSONEncoder.niannian.encode(payload)
    }
}
