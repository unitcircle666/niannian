import Foundation

struct LunarDate: Equatable {
    let year: Int
    let month: Int
    let day: Int
    let isLeapMonth: Bool
}

struct LunarConverter {
    private let lunarCalendar = Calendar(identifier: .chinese)
    private let gregorianCalendar = Calendar(identifier: .gregorian)

    /// 公历 Date → LunarDate (using Apple's NSCalendar 中国农历 implementation)
    func toLunar(_ date: Date) -> LunarDate {
        let comps = lunarCalendar.dateComponents([.year, .month, .day, .isLeapMonth], from: date)
        return LunarDate(
            year: comps.year ?? 0,
            month: comps.month ?? 0,
            day: comps.day ?? 0,
            isLeapMonth: comps.isLeapMonth ?? false
        )
    }

    /// LunarDate → 公历 Date
    func toGregorian(year: Int, month: Int, day: Int, isLeapMonth: Bool) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.isLeapMonth = isLeapMonth
        return lunarCalendar.date(from: comps) ?? Date()
    }
}
