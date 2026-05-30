import SwiftUI

/// 当前选定语言对应的 .lproj bundle 快照，供 `loc()` 在任意隔离域读取。
/// 仅 `LocalizationManager`（@MainActor）在 init / 语言变更时写入，读多写少。
/// `ThemePalette` / `AnniversaryCategory` 等非隔离类型也要用 `loc()`，故设全局而非走单例属性。
nonisolated(unsafe) private var localizationBundle: Bundle = .main

/// 用当前选定语言解析本地化字符串。
/// `String(localized:)` 不跟随 SwiftUI `environment(\.locale)`（只影响格式化，不切换 .strings 表），
/// 故显式传入语言 bundle，保证所有调用站点随应用内语言切换更新。
func loc(_ key: String.LocalizationValue) -> String {
    String(localized: key, bundle: localizationBundle)
}

/// 应用内语言切换中枢。持久化用户选择、维护 `localizationBundle` 快照，
/// 并暴露 `locale` 供根视图注入 environment，实现免重启切换界面语言。
/// 单例：语言是全局状态，全 App 共用一份。
@MainActor
@Observable
final class LocalizationManager {
    static let shared = LocalizationManager()

    /// 当前语言。写入即持久化并刷新 `localizationBundle` 快照。
    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: AppSettings.languageKey)
            localizationBundle = Self.bundle(for: language)
        }
    }

    /// 注入根视图的 locale，使日期 / 数字格式与界面语言一致；`.system` 时取系统首选。
    var locale: Locale {
        if let code = language.code {
            Locale(identifier: code)
        } else {
            Locale(identifier: Locale.preferredLanguages.first ?? "zh-Hans")
        }
    }

    /// 从持久化恢复并立即刷新快照，保证冷启动语言与上次选择一致。
    /// init 内 didSet 不触发，故手动设一次 `localizationBundle`。
    private init() {
        let saved = UserDefaults.standard.string(forKey: AppSettings.languageKey)
        language = saved.flatMap(AppLanguage.init(rawValue:)) ?? .system
        localizationBundle = Self.bundle(for: language)
    }

    /// 取指定语言对应的 .lproj bundle；`.system` 或资源缺失时回退 `.main`（系统默认）。
    private static func bundle(for language: AppLanguage) -> Bundle {
        guard
            let code = language.code,
            let path = Bundle.main.path(forResource: code, ofType: "lproj"),
            let bundle = Bundle(path: path)
        else {
            return .main
        }
        return bundle
    }
}
