import SwiftUI

enum ColorTokens {
    static let scaffold       = Color(hex: 0xF4FAFE)   // 亮冷白底，去暖黄灰，整体提亮
    static let canvas         = Color(hex: 0xEAF0F5)   // 冷白卡背景，与 scaffold 协调
    static let card           = Color(hex: 0xFFFFFF)
    static let textPrimary    = Color(hex: 0x2B3640)   // 冷深蓝灰正文，配冷白底更干净
    static let textSecondary  = Color(hex: 0x5F6B76)
    static let textDisabled   = Color(hex: 0xA6B3BE)
    static let divider        = Color(hex: 0xE5ECF2)
    static let success        = Color(hex: 0xB5C99A)
    static let danger         = Color(hex: 0xC97D78)   // 低饱和柔红，用于删除（不刺眼，配中性调性）
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
