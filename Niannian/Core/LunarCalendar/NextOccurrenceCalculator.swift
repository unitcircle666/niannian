import Foundation

struct NextOccurrenceCalculator {
    let converter: LunarConverter

    /// 计算 reference 时刻之后的下一次发生日期。
    /// - .once: 直接返回 dueDate
    /// - .anniversary + .gregorian: 公历每年同月日
    /// - .anniversary + .lunar: 农历每年同月日（处理闰月，闰月若该年不存在 fallback 到平月）
    func next(after reference: Date, dueDate: Date, type: ReminderType, calendarKind: CalendarKind) -> Date? {
        switch type {
        case .once:
            return dueDate
        case .anniversary:
            switch calendarKind {
            case .gregorian: return nextGregorianAnniversary(after: reference, anchor: dueDate)
            case .lunar:     return nextLunarAnniversary(after: reference, anchor: dueDate)
            }
        }
    }

    private func nextGregorianAnniversary(after reference: Date, anchor: Date) -> Date? {
        let gcal = Calendar(identifier: .gregorian)
        let anchorComps = gcal.dateComponents([.month, .day, .hour, .minute], from: anchor)
        let refYear = gcal.component(.year, from: reference)
        var comps = DateComponents()
        comps.year = refYear
        comps.month = anchorComps.month
        comps.day = anchorComps.day
        comps.hour = anchorComps.hour
        comps.minute = anchorComps.minute
        var candidate = gcal.date(from: comps)!
        if candidate <= reference {
            comps.year = refYear + 1
            candidate = gcal.date(from: comps)!
        }
        return candidate
    }

    private func nextLunarAnniversary(after reference: Date, anchor: Date) -> Date? {
        let anchorLunar = converter.toLunar(anchor)
        let gcal = Calendar(identifier: .gregorian)
        let lunarCal = Calendar(identifier: .chinese)
        let refYearChinese = lunarCal.component(.year, from: reference)
        let anchorHourMinute = gcal.dateComponents([.hour, .minute], from: anchor)

        // Pass 1: search up to 19 years (Metonic cycle) honoring the leapness flag
        for yearOffset in 0..<19 {
            let tryYear = refYearChinese + yearOffset
            var comps = DateComponents()
            comps.year = tryYear
            comps.month = anchorLunar.month
            comps.day = anchorLunar.day
            comps.isLeapMonth = anchorLunar.isLeapMonth
            comps.hour = anchorHourMinute.hour
            comps.minute = anchorHourMinute.minute
            if let candidate = lunarCal.date(from: comps), candidate > reference {
                return candidate
            }
        }

        // Pass 2: if anchor was a leap month, fall back to non-leap same month/day
        if anchorLunar.isLeapMonth {
            for yearOffset in 0..<3 {
                let tryYear = refYearChinese + yearOffset
                var comps = DateComponents()
                comps.year = tryYear
                comps.month = anchorLunar.month
                comps.day = anchorLunar.day
                comps.isLeapMonth = false
                comps.hour = anchorHourMinute.hour
                comps.minute = anchorHourMinute.minute
                if let candidate = lunarCal.date(from: comps), candidate > reference {
                    return candidate
                }
            }
        }
        return nil
    }
}
