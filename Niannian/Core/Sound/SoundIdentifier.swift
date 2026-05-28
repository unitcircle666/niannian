import Foundation

enum SoundIdentifier: String, CaseIterable, Codable {
    case ding, bell, drop, piano, celebrate, silent

    var fileName: String? {
        switch self {
        case .silent:    return nil
        case .ding:      return "ding"
        case .bell:      return "bell"
        case .drop:      return "drop"
        case .piano:     return "piano"
        case .celebrate: return "celebrate"
        }
    }

    var displayName: String {
        switch self {
        case .ding:      return String(localized: "sound_ding")
        case .bell:      return String(localized: "sound_bell")
        case .drop:      return String(localized: "sound_drop")
        case .piano:     return String(localized: "sound_piano")
        case .celebrate: return String(localized: "sound_celebrate")
        case .silent:    return String(localized: "sound_silent")
        }
    }
}
