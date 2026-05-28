import Foundation

enum DaysUntil {
    /// 计算 from 到 to 之间相隔的整数天数 (按公历日历的"日"为单位).
    /// 同一天返回 0，明天返回 1，等等。
    static func days(from: Date, to: Date) -> Int {
        let cal = Calendar(identifier: .gregorian)
        let fromStart = cal.startOfDay(for: from)
        let toStart = cal.startOfDay(for: to)
        let components = cal.dateComponents([.day], from: fromStart, to: toStart)
        return components.day ?? 0
    }
}
