import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    private let repo: ReminderRepository
    private let calculator: NextOccurrenceCalculator
    private let now: () -> Date

    var grouped: [HomeSection: [Reminder]] = [:]

    init(
        repo: ReminderRepository,
        calculator: NextOccurrenceCalculator,
        now: @escaping () -> Date = { Date() }
    ) {
        self.repo = repo
        self.calculator = calculator
        self.now = now
    }

    /// 接受由 @Query 提供的 reminders 数组,按全局提前窗口重算 grouped。
    /// 不自己 fetch,避免与 SwiftData 自动响应链脱钩。
    func reload(reminders: [Reminder], advanceDays: Int) {
        grouped = Self.group(reminders, now: now(), advanceDays: advanceDays, calculator: calculator)
    }

    /// 完成即硬删除。无回收站。
    func complete(_ r: Reminder) throws {
        try repo.delete(r)
    }

    /// 纯函数:把 reminders 按下一次发生时间分组。
    /// HomeView 直接调用作为 @Query 的派生计算值,避免异步 reload 回填的渲染竞态。
    /// `advanceDays`:纪念日只在"距今 <= advanceDays"时进首页;一次性不受此限。
    static func group(
        _ reminders: [Reminder],
        now: Date,
        advanceDays: Int,
        calculator: NextOccurrenceCalculator
    ) -> [HomeSection: [Reminder]] {
        var result: [HomeSection: [Reminder]] = [:]
        let cal = Calendar(identifier: .gregorian)
        for r in reminders {
            guard let occurrence = calculator.next(after: now, dueDate: r.dueDate, type: r.type, calendarKind: r.calendarKind) else { continue }
            let days = DaysUntil.days(from: now, to: occurrence)
            // 纪念日超出提前窗口则不在首页展示(仍可在纪念日列表页看到)
            if r.type == .anniversary && days > advanceDays { continue }
            let section: HomeSection
            if r.type == .once && occurrence < now {
                section = .expired                       // 一次性过点即进「已过期」
            } else if days <= 0 {
                section = .today                         // 今天且未过点
            } else if days == 1 {
                section = .tomorrow
            } else if cal.isDate(occurrence, equalTo: now, toGranularity: .weekOfYear) {
                section = .thisWeek
            } else {
                section = .upcoming
            }
            result[section, default: []].append(r)
        }
        return result
    }
}
