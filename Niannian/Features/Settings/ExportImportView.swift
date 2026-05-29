import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ExportImportView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.default.rawValue
    @State private var exportedURL: URL?
    @State private var showingShare = false
    @State private var showingImporter = false
    @State private var importSummary: String?

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Spacer().frame(height: 24)

                Text("backup_intro")
                    .font(.system(size: 14))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                Button {
                    exportNow()
                } label: {
                    Label(String(localized: "backup_export"), systemImage: "square.and.arrow.up")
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
                    Label(String(localized: "backup_restore"), systemImage: "square.and.arrow.down")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ColorTokens.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(ColorTokens.card)
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 24)

                if let importSummary = importSummary {
                    Text(importSummary)
                        .font(.system(size: 13))
                        .foregroundStyle(ColorTokens.textSecondary)
                        .padding(.horizontal, 24)
                }
            }
        }
        .background(ColorTokens.scaffold)
        .navigationTitle(Text("backup_nav_title"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingShare) {
            if let url = exportedURL {
                ShareSheet(items: [url])
            }
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result: result)
        }
    }

    private func exportNow() {
        let repo = ReminderRepository(context: context)
        let exporter = BackupExporter(repo: repo)
        guard let data = try? exporter.exportToJSON() else { return }
        let tmpURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("niannian-backup.json")
        do {
            try data.write(to: tmpURL, options: .atomic)
            exportedURL = tmpURL
            showingShare = true
        } catch {
            // 静默失败
        }
    }

    private func handleImport(result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        // 注意：file importer 拿到的 URL 是 security-scoped
        let didStartAccess = url.startAccessingSecurityScopedResource()
        defer { if didStartAccess { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { return }
        let repo = ReminderRepository(context: context)
        let importer = BackupImporter(repo: repo)
        do {
            let count = try importer.importFromJSON(data)
            importSummary = String(format: String(localized: "backup_success_format"), count)
        } catch {
            importSummary = String(localized: "backup_failed")
        }
    }
}
