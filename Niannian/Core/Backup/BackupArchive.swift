import Foundation

/// 备份 zip 包的约定。导出 / 导入两端共用，保证条目名一致。
/// 用 zip 而非裸 JSON：导出物是不透明备份包，用户不直接看到明文数据，也更符合"备份文件"直觉。
enum BackupArchive {
    /// zip 内唯一 JSON 条目的文件名（导入按此名定位）。
    static let entryName = "niannian-backup.json"
    /// 分享面板里呈现给用户的 zip 文件名。
    static let fileName = "niannian-backup.zip"
}

/// 备份打包 / 解包过程的错误。
enum BackupArchiveError: Error {
    /// 内存 zip 创建后取不到字节。
    case archiveCreationFailed
    /// zip 内找不到约定的 JSON 条目（文件损坏或非本 App 导出）。
    case entryNotFound
}
