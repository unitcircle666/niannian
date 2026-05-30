import Foundation
import ZIPFoundation

@MainActor
struct BackupExporter {
    let repo: ReminderRepository

    /// 把全部提醒打包成内存 zip，返回 zip 字节。内部复用 `exportToJSON()`。
    func exportToZIP() throws -> Data {
        let json = try exportToJSON()
        let archive = try Archive(accessMode: .create)
        try archive.addEntry(
            with: BackupArchive.entryName,
            type: .file,
            uncompressedSize: Int64(json.count)
        ) { position, size in
            json.subdata(in: Int(position)..<Int(position) + size)
        }
        guard let data = archive.data else { throw BackupArchiveError.archiveCreationFailed }
        return data
    }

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
