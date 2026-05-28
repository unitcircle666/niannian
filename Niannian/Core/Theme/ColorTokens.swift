import SwiftUI

enum ColorTokens {
    static let scaffold       = Color(hex: 0xFAF7F4)
    static let canvas         = Color(hex: 0xF2EDE8)
    static let card           = Color(hex: 0xFFFFFF)
    static let textPrimary    = Color(hex: 0x3D3A35)
    static let textSecondary  = Color(hex: 0x6F6962)
    static let textDisabled   = Color(hex: 0xB0A89F)
    static let divider        = Color(hex: 0xECE6DF)
    static let success        = Color(hex: 0xB5C99A)
    static let birthdayBg     = Color(hex: 0xF8DDE0)
    static let birthdayInk    = Color(hex: 0xB26B7E)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
