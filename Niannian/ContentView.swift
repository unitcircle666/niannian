import SwiftUI

struct ContentView: View {
    @AppStorage("guide.seen") private var guideSeen: Bool = false
    @AppStorage("privacy.consented") private var privacyConsented: Bool = false
    @AppStorage("settings.crashReporting") private var crashReportingEnabled: Bool = true
    @State private var localization = LocalizationManager.shared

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
        // 注入选定语言：environment(\.locale) 统一日期 / 数字格式；
        // id(language) 在切换时强制整树重建，让已渲染的本地化字符串重新解析。
        .environment(\.locale, localization.locale)
        .id(localization.language)
        .task {
            CrashReporter.shared.bootIfAllowed(consented: privacyConsented, enabled: crashReportingEnabled)
        }
        .onChange(of: privacyConsented) { _, consented in
            CrashReporter.shared.bootIfAllowed(consented: consented, enabled: crashReportingEnabled)
        }
    }
}
