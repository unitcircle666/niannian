import Foundation

/// 应用内可选语言。`.system` 跟随系统，其余强制指定，免重启切换界面语言。
/// 取值由 `LocalizationManager` 持久化并应用到 `Bundle.main` 的 .lproj。
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case zhHans
    case zhHant
    case en
    case ja
    case ko
    case de
    case fr
    case es

    var id: String { rawValue }

    /// 对应资源名 / Locale code；`.system` 返回 nil（跟随系统，不强制指定 .lproj）。
    var code: String? {
        switch self {
        case .system: nil
        case .zhHans: "zh-Hans"
        case .zhHant: "zh-Hant"
        case .en:     "en"
        case .ja:     "ja"
        case .ko:     "ko"
        case .de:     "de"
        case .fr:     "fr"
        case .es:     "es"
        }
    }

    /// 选择列表里的展示名。语言项用各自母语名（endonym），按惯例不翻译；
    /// 仅「跟随系统」走本地化，随当前界面语言变化。
    var displayName: String {
        switch self {
        case .system: loc("language_system")
        case .zhHans: "简体中文"
        case .zhHant: "繁體中文"
        case .en:     "English"
        case .ja:     "日本語"
        case .ko:     "한국어"
        case .de:     "Deutsch"
        case .fr:     "Français"
        case .es:     "Español"
        }
    }

    /// 判断当前语言是否中文环境（决定是否展示农历相关设置）。农历为中国（含繁中地区）特有。
    /// `.system` 时回退系统首选语言前缀判断，便于单测注入。
    static func isChinese(
        _ language: AppLanguage,
        systemPreferred: [String] = Locale.preferredLanguages
    ) -> Bool {
        switch language {
        case .zhHans, .zhHant: true
        case .system: systemPreferred.contains { $0.hasPrefix("zh") }
        default: false
        }
    }

    /// 农历显示风格。决定是否显示农历及其写法（中文 / 韩语）。
    enum LunarStyle: Equatable { case zh, ko }

    /// 当前语言的农历风格：中文系→.zh、韩语→.ko、其余 nil（不显示农历）。
    /// 日本已废农历、西语无农历文化，均返回 nil。`.system` 看系统首选语言前缀。
    static func lunarStyle(
        _ language: AppLanguage,
        systemPreferred: [String] = Locale.preferredLanguages
    ) -> LunarStyle? {
        switch language {
        case .zhHans, .zhHant: return .zh
        case .ko: return .ko
        case .system:
            guard let first = systemPreferred.first else { return nil }
            if first.hasPrefix("zh") { return .zh }
            if first.hasPrefix("ko") { return .ko }
            return nil
        default: return nil
        }
    }

    /// 是否显示农历（= 有农历风格）。供 compose 门控、设置等使用。
    static func usesLunar(
        _ language: AppLanguage,
        systemPreferred: [String] = Locale.preferredLanguages
    ) -> Bool {
        lunarStyle(language, systemPreferred: systemPreferred) != nil
    }
}
