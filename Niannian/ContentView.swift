import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("guide.seen") private var guideSeen: Bool = false

    var body: some View {
        Group {
            if guideSeen {
                HomeView()
                    .task {
                        let perm = await PermissionRequester.shared.current()
                        if perm == .unknown {
                            _ = await PermissionRequester.shared.request()
                        }
                        let repo = ReminderRepository(context: context)
                        let exporter = BackupExporter(repo: repo)
                        let sync = ICloudDriveSync(exporter: exporter)
                        await sync.performDailyBackup()
                    }
            } else {
                GuideView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: guideSeen)
    }
}
