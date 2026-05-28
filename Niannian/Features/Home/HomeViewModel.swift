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

    /// 接受由 @Query 提供的 reminders 数组,重算 grouped。
    /// 不自己 fetch,避免与 SwiftData 自动响应链脱钩。
    func reload(reminders: [Reminder]) {
        var result: [HomeSection: [Reminder]] = [:]
        let nowDate = now()
        let cal = Calendar(identifier: .gregorian)
        for r in reminders {
            guard let occurrence = calculator.next(after: nowDate, dueDate: r.dueDate, type: r.type, calendarKind: r.calendarKind) else { continue }
            let days = DaysUntil.days(from: nowDate, to: occurrence)
            let section: HomeSection
            if days <= 0 { section = .today }
            else if days == 1 { section = .tomorrow }
            else if cal.isDate(occurrence, equalTo: nowDate, toGranularity: .weekOfYear) { section = .thisWeek }
            else { section = .upcoming }
            result[section, default: []].append(r)
        }
        self.grouped = result
    }

    /// 完成即硬删除。无回收站。
    func complete(_ r: Reminder) throws {
        try repo.delete(r)
    }
}
