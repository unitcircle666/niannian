import Foundation

/// 应用内可选语言。`.system` 跟随系统，其余强制指定，免重启切换界面语言。
/// 取值由 `LocalizationManager` 持久化并应用到 `Bundle.main` 的 .lproj。
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case zhHans
    case en

    var id: String { rawValue }

    /// 对应资源名 / Locale code；`.system` 返回 nil（跟随系统，不强制指定 .lproj）。
    var code: String? {
        switch self {
        case .system: nil
        case .zhHans: "zh-Hans"
        case .en:     "en"
        }
    }

    /// 选择列表里的展示名。语言项用各自母语名（endonym），按惯例不翻译；
    /// 仅「跟随系统」走本地化，随当前界面语言变化。
    var displayName: String {
        switch self {
        case .system: loc("language_system")
        case .zhHans: "简体中文"
        case .en:     "English"
        }
    }

    /// 判断当前语言是否中文环境（决定是否展示农历相关设置）。
    /// `.system` 时回退系统首选语言前缀判断，便于单测注入。
    static func isChinese(
        _ language: AppLanguage,
        systemPreferred: [String] = Locale.preferredLanguages
    ) -> Bool {
        switch language {
        case .zhHans: true
        case .en:     false
        case .system: systemPreferred.contains { $0.hasPrefix("zh") }
        }
    }
}
