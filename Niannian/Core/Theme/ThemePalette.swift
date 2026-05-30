import SwiftUI

enum ThemePalette: String, CaseIterable, Codable {
    case slate, pink, purple, blue, amber

    var primary: Color {
        switch self {
        case .slate:  Color(hex: 0xA6BFD0)
        case .pink:   Color(hex: 0xF2B0C2)
        case .purple: Color(hex: 0xC4B2EE)
        case .blue:   Color(hex: 0x8FC8EC)
        case .amber:  Color(hex: 0xF0D08C)
        }
    }

    var primaryDeep: Color {
        switch self {
        case .slate:  Color(hex: 0x5E84A6)
        case .pink:   Color(hex: 0xE06A8C)
        case .purple: Color(hex: 0x8E6BD6)
        case .blue:   Color(hex: 0x4795CC)
        case .amber:  Color(hex: 0xD49A3E)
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

    static let `default`: ThemePalette = .blue
}
