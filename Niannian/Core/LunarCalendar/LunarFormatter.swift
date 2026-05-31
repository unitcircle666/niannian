import Foundation

/// 把农历日期格式化为当前语言的显示串。仅中文（zh-Hans/zh-Hant）与韩语（ko）有意义，
/// 其余语言返回 nil（调用方回退公历显示）。
/// 用确定性手工映射而非 DateFormatter，保证各语言输出可被单测钉死、不受系统历法格式化差异影响。
struct LunarFormatter {

    /// 农历月名（index 0 = 正月 … 11 = 腊月）。
    private static let zhMonths = ["正月", "二月", "三月", "四月", "五月", "六月",
                                   "七月", "八月", "九月", "十月", "冬月", "腊月"]
    /// 中文数字 1..10（index 0 占位）。
    private static let zhNum = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]

    /// 将农历日期格式化为当前语言的显示串；不支持的语言返回 nil。
    func string(for lunar: LunarDate, language: AppLanguage) -> String? {
        switch AppLanguage.lunarStyle(language) {
        case .zh: return zhString(lunar)
        case .ko: return koString(lunar)
        case nil: return nil
        }
    }

    /// 中文写法：闰? + 月名 + 日（六月初四 / 闰六月初四）。月份由 Calendar(.chinese) 保证 1...12。
    private func zhString(_ l: LunarDate) -> String {
        let leap = l.isLeapMonth ? "闰" : ""
        return leap + Self.zhMonths[l.month - 1] + zhDay(l.day)
    }

    /// 中文日写法：初一..初十 / 十一..十九 / 二十 / 廿一..廿九 / 三十。
    private func zhDay(_ d: Int) -> String {
        switch d {
        case 1...10:  return "初" + Self.zhNum[d]
        case 11...19: return "十" + Self.zhNum[d - 10]
        case 20:      return "二十"
        case 21...29: return "廿" + Self.zhNum[d - 20]
        case 30:      return "三十"
        default:      return "\(d)"
        }
    }

    /// 韩语写法：음력 [윤]M월 d일。
    private func koString(_ l: LunarDate) -> String {
        let leap = l.isLeapMonth ? "윤" : ""
        return "음력 \(leap)\(l.month)월 \(l.day)일"
    }
}
