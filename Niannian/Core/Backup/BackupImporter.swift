import Foundation
import SwiftData

enum BackupImportError: Error {
    case unsupportedSchemaVersion
}

@MainActor
struct BackupImporter {
    let repo: ReminderRepository

    @discardableResult
    func importFromJSON(_ data: Data) throws -> Int {
        let payload = try JSONDecoder.niannian.decode(BackupPayload.self, from: data)
        guard payload.schemaVersion == 1 else { throw BackupImportError.unsupportedSchemaVersion }
        var imported = 0
        for dto in payload.reminders {
            try mergeOrInsert(dto: dto)
            imported += 1
        }
        return imported
    }

    private func mergeOrInsert(dto: BackupReminderDTO) throws {
        let id = dto.id
        let descriptor = FetchDescriptor<Reminder>(predicate: #Predicate { $0.id == id })
        let existing = (try? repo.context.fetch(descriptor))?.first

        if let existing = existing {
            // 冲突：保留 createdAt 较新的
            if dto.createdAt > existing.createdAt {
                existing.title = dto.title
                existing.typeRaw = dto.type
                existing.dueDate = dto.dueDate
                existing.calendarRaw = dto.calendarKind
                existing.notifyAdvanceDays = dto.notifyAdvanceDays
                existing.createdAt = dto.createdAt
                try repo.context.save()
            }
        } else {
            let r = Reminder(
                title: dto.title,
                type: ReminderType(rawValue: dto.type) ?? .once,
                dueDate: dto.dueDate,
                calendarKind: CalendarKind(rawValue: dto.calendarKind) ?? .gregorian,
                notifyAdvanceDays: dto.notifyAdvanceDays
            )
            r.id = dto.id
            r.createdAt = dto.createdAt
            repo.context.insert(r)
            try repo.context.save()
        }
    }
}
