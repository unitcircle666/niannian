import Foundation

/// 集中管理 @AppStorage 的 key 与默认值，避免散落字符串拼写错误。
enum AppSettings {
    static let themeKey              = "settings.theme"
    static let hapticKey             = "settings.haptic"
    static let showLunarKey          = "settings.showLunar"
    static let skipDeleteConfirmKey  = "settings.skipDeleteConfirm"
    static let skipCompleteConfirmKey = "settings.skipCompleteConfirm"
    static let annivAdvanceDaysKey   = "settings.annivAdvanceDays"
    static let annivIntroSeenKey     = "guide.annivIntroSeen"
    static let languageKey           = "settings.language"

    static let defaultAdvanceDays = 7
    /// 提前提醒可选档位（天）；30 表示"到期前每天提醒"。
    static let advanceOptions = [0, 3, 7, 15, 30]
}
