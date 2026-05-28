import Foundation

enum ReminderType: String, Codable, CaseIterable {
    case once         // 一次性提醒
    case anniversary  // 年度纪念日
}
