import Sentry

/// 崩溃上报门面。全局单例 `shared`，`bootIfAllowed` 幂等：
/// 仅当用户已同意隐私政策且开关打开时初始化 Sentry，且整生命周期只初始化一次。
/// startSentry 可注入，便于单测不触真实 SDK。
@MainActor
final class CrashReporter {

    /// App 运行期共用的单例。
    static let shared = CrashReporter()

    /// 实际启动 SDK 的动作；生产默认 `defaultStart`，测试可注入桩。
    private let startSentry: () -> Void

    /// 是否已启动，保证幂等。
    private var started = false

    /// - Parameter startSentry: 启动 SDK 的闭包，默认走真实 Sentry 初始化。
    init(startSentry: @escaping () -> Void = CrashReporter.defaultStart) {
        self.startSentry = startSentry
    }

    /// 满足门控则启动崩溃上报，已启动直接返回。
    /// - Parameters:
    ///   - consented: 用户是否已同意隐私政策（首启同意门）。
    ///   - enabled: 设置页开关状态。
    func bootIfAllowed(consented: Bool, enabled: Bool) {
        guard !started, CrashReporterGate.shouldBoot(consented: consented, enabled: enabled) else { return }
        started = true
        startSentry()
    }

    /// 真实 Sentry 初始化：数据最小化——不带 PII、不留面包屑、不采性能，
    /// 绝不上报任何用户提醒内容。DSN 为公开 ingest key，可入库。
    private static func defaultStart() {
        SentrySDK.start { options in
            options.dsn = dsn
            options.sendDefaultPii = false
            options.tracesSampleRate = 0.0
            options.enableAutoPerformanceTracing = false
            options.maxBreadcrumbs = 0
            options.beforeBreadcrumb = { _ in nil }
        }
    }

    /// Sentry 项目 DSN（EU/de 节点，公开 ingest key，可入库）。
    private static let dsn = "https://1f9f229871398bce11dbb020472f71f8@o4511487552585728.ingest.de.sentry.io/4511487555862608"
}
