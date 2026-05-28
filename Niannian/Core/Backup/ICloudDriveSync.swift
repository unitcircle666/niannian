import Foundation

@MainActor
final class ICloudDriveSync {
    let exporter: BackupExporter
    private static let containerID = "iCloud.com.dwy.niannian"
    private static let retentionDays = 7

    init(exporter: BackupExporter) {
        self.exporter = exporter
    }

    /// 每日写一份 .json 到 iCloud Ubiquitous Container 的 Documents/ 目录。
    /// 保留最近 7 天的备份，更老的自动删除。
    func performDailyBackup() async {
        guard let containerURL = FileManager.default.url(forUbiquityContainerIdentifier: Self.containerID) else {
            return  // iCloud 不可用（账户未登录或权限未启）
        }
        let docsURL = containerURL.appendingPathComponent("Documents", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: docsURL, withIntermediateDirectories: true)
            let data = try exporter.exportToJSON()
            let dateString = String(ISO8601DateFormatter().string(from: Date()).prefix(10))
            let fileName = "niannian-backup-\(dateString).json"
            let fileURL = docsURL.appendingPathComponent(fileName)
            try data.write(to: fileURL, options: .atomic)
            await pruneOldBackups(in: docsURL, keepDays: Self.retentionDays)
        } catch {
            // 静默失败 — 不影响主流程
        }
    }

    private func pruneOldBackups(in dir: URL, keepDays: Int) async {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: nil
        ) else { return }
        let cutoff = Date().addingTimeInterval(-Double(keepDays) * 86400)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.locale = Locale(identifier: "en_US_POSIX")
        for f in files {
            let name = f.lastPathComponent
            guard name.hasPrefix("niannian-backup-"), name.hasSuffix(".json") else { continue }
            let dateString = String(name.dropFirst("niannian-backup-".count).dropLast(".json".count))
            guard let fileDate = formatter.date(from: dateString) else { continue }
            if fileDate < cutoff {
                try? FileManager.default.removeItem(at: f)
            }
        }
    }
}
