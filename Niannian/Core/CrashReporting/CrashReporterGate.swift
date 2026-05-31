/// 崩溃上报初始化门控。纯函数，便于单测，不触碰 SDK 或持久层。
enum CrashReporterGate {

    /// 是否允许初始化崩溃上报 SDK。
    /// - Parameters:
    ///   - consented: 用户是否已在首启同意隐私政策。
    ///   - enabled: 设置页「崩溃诊断」开关是否打开。
    /// - Returns: 仅二者皆真时为 `true`。
    static func shouldBoot(consented: Bool, enabled: Bool) -> Bool {
        consented && enabled
    }
}
