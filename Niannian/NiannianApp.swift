import SwiftUI
import SwiftData

@main
struct NiannianApp: App {
    init() {
        Task { @MainActor in
            await PurchaseService.shared.loadProduct()
            await PurchaseService.shared.restore()
        }
        Task.detached(priority: .background) {
            await PurchaseService.shared.observeUpdates()
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear { Haptic.prepare() }
        }
        .modelContainer(for: [Reminder.self, Thought.self])
    }
}
