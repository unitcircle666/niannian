import Foundation

/// 纪念日类型。仅 `ReminderType.anniversary` 有意义；决定卡片图标与列表分类。
/// rawValue 用于 SwiftData 持久化与 JSON 备份，禁止改动既有值。
enum AnniversaryCategory: String, Codable, CaseIterable {
    case birthday   // 生日
    case wedding    // 结婚纪念日
    case other      // 其他重要日子

    /// 卡片 / 选择器使用的 SF Symbol 矢量图标名（禁止 emoji，见 CLAUDE.md 视觉调性）。
    var iconName: String {
        switch self {
        case .birthday: return "gift"
        case .wedding:  return "heart"
        case .other:    return "calendar"
        }
    }

    /// 本地化显示名。
    var displayName: String {
        switch self {
        case .birthday: return String(localized: "anniv_cat_birthday")
        case .wedding:  return String(localized: "anniv_cat_wedding")
        case .other:    return String(localized: "anniv_cat_other")
        }
    }
}
