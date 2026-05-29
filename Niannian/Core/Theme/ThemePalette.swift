import SwiftUI

enum ThemePalette: String, CaseIterable, Codable {
    case slate, pink, purple, blue, amber

    var primary: Color {
        switch self {
        case .slate:  Color(hex: 0xAAB7BF)
        case .pink:   Color(hex: 0xE8B4B8)
        case .purple: Color(hex: 0xC9B4E8)
        case .blue:   Color(hex: 0xB4D8E8)
        case .amber:  Color(hex: 0xE8D6B4)
        }
    }

    var primaryDeep: Color {
        switch self {
        case .slate:  Color(hex: 0x6E7F8A)
        case .pink:   Color(hex: 0xD4889A)
        case .purple: Color(hex: 0xA98AD4)
        case .blue:   Color(hex: 0x8AB4D4)
        case .amber:  Color(hex: 0xC9AE7E)
        }
    }

    /// 是否走「浪漫 / 少女」装饰风（花瓣 confetti、郁金香、心形、🎂）。
    /// 仅花主题为 true，中性主题走极简。详见 CLAUDE.md「视觉调性」节。
    var isDecorative: Bool { self == .pink }

    var displayName: String {
        switch self {
        case .slate:  return String(localized: "theme_slate")
        case .pink:   return String(localized: "theme_pink")
        case .purple: return String(localized: "theme_purple")
        case .blue:   return String(localized: "theme_blue")
        case .amber:  return String(localized: "theme_amber")
        }
    }

    static let `default`: ThemePalette = .slate
}
