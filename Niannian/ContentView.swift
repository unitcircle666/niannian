import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var context

    var body: some View {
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
    }
}
