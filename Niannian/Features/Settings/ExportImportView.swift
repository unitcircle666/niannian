import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// 待分享的导出文件。用 Identifiable 驱动 `.sheet(item:)`，比 isPresented + 旁路状态更可靠。
private struct ExportFile: Identifiable {
    let id = UUID()
    let url: URL
}

struct ExportImportView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.default.rawValue
    @State private var exportFile: ExportFile?
    @State private var showingImporter = false
    @State private var statusMessage: String?

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Spacer().frame(height: 24)

                Text(loc("backup_intro"))
                    .font(.system(size: 14))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                Button {
                    exportNow()
                } label: {
                    Label(loc("backup_export"), systemImage: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [theme.primary, theme.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 24)

                Button {
                    showingImporter = true
                } label: {
                    Label(loc("backup_restore"), systemImage: "square.and.arrow.down")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.primaryDeep)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(ColorTokens.card)
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 24)

                if let statusMessage {
                    Text(statusMessage)
                        .font(.system(size: 13))
                        .foregroundStyle(ColorTokens.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
            }
        }
        .background(ColorTokens.scaffold)
        .navigationTitle(Text(loc("backup_nav_title")))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $exportFile) { file in
            ShareSheet(items: [file.url])
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.zip],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result: result)
        }
    }

    /// 导出：打包 zip -> 写临时文件 -> 触发分享面板。失败时显式提示，不再静默吞掉。
    private func exportNow() {
        statusMessage = nil
        let exporter = BackupExporter(repo: ReminderRepository(context: context))
        do {
            let data = try exporter.exportToZIP()
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(BackupArchive.fileName)
            try data.write(to: url, options: .atomic)
            exportFile = ExportFile(url: url)
        } catch {
            statusMessage = loc("backup_export_failed")
        }
    }

    /// 导入：读取 zip -> 解包 JSON -> 合并入库。security-scoped URL 需显式开关访问。
    private func handleImport(result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        let didStartAccess = url.startAccessingSecurityScopedResource()
        defer { if didStartAccess { url.stopAccessingSecurityScopedResource() } }
        let importer = BackupImporter(repo: ReminderRepository(context: context))
        do {
            let data = try Data(contentsOf: url)
            let count = try importer.importFromZIP(data)
            statusMessage = String(format: loc("backup_success_format"), count)
        } catch {
            statusMessage = loc("backup_failed")
        }
    }
}
