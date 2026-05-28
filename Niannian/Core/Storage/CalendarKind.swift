import Foundation

enum CalendarKind: String, Codable, CaseIterable {
    case gregorian   // 公历
    case lunar       // 农历（仅 anniversary 有意义）
}
