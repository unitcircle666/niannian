import SwiftUI

struct ContentView: View {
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
                    }
            } else {
                GuideView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: guideSeen)
    }
}
