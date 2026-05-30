import Foundation
import UserNotifications

/// 通知调度器：为每条 reminder 安排系统通知。
/// 纪念日按全局 advanceDays 设置生成提前提醒，最多 30 条每日。
/// 注意：iOS 单 app 待定通知上限 64。多个纪念日 ×30 天可能触顶；
/// 本版接受该限制，后续可改为只为最近 N 个纪念日排每日提醒。
@MainActor
final class NotificationScheduler {
    private let calculator: NextOccurrenceCalculator
    private let center = UNUserNotificationCenter.current()

    /// 初始化，注入 NextOccurrenceCalculator 以计算下一次发生时间。
    init(calculator: NextOccurrenceCalculator) {
        self.calculator = calculator
    }

    /// 计算纪念日提前提醒的触发日期（纯函数，便于单测）。
    /// - advanceDays == 0：不提前（仅当天主提醒），返回空数组。
    /// - 1..<30：到期前 advanceDays 天一条，早于 now 的过滤掉。
    /// - >=30：到期前 30 天起每天一条，早于 now 的过滤掉。
    static func advanceDates(next: Date, advanceDays: Int, now: Date) -> [Date] {
        guard advanceDays > 0 else { return [] }
        let cal = Calendar(identifier: .gregorian)
        if advanceDays >= 30 {
            return (1...30).compactMap { cal.date(byAdding: .day, value: -$0, to: next) }.filter { $0 > now }
        }
        if let dDate = cal.date(byAdding: .day, value: -advanceDays, to: next), dDate > now { return [dDate] }
        return []
    }

    /// 读取全局提前天数。UserDefaults 未设置过时返回默认值（defaultAdvanceDays=7），
    /// 避免 integer(forKey:) 缺键时返回 0 导致静默不提醒。
    private static func globalAdvanceDays() -> Int {
        UserDefaults.standard.object(forKey: AppSettings.annivAdvanceDaysKey) == nil
            ? AppSettings.defaultAdvanceDays
            : UserDefaults.standard.integer(forKey: AppSettings.annivAdvanceDaysKey)
    }

    /// 调度一个 reminder 的所有相关通知。会先清掉旧的，避免重复。
    func schedule(_ r: Reminder) async {
        await cancel(reminderId: r.id)
        guard let next = calculator.next(after: Date(), dueDate: r.dueDate, type: r.type, calendarKind: r.calendarKind) else {
            return
        }

        // 主提醒
        await scheduleSingle(
            at: next,
            reminderId: r.id,
            title: r.title,
            body: bodyFor(r),
            identifierSuffix: "main"
        )

        // 纪念日：按全局提前设置排提前提醒（每条独立 identifier 后缀，便于取消）
        if r.type == .anniversary {
            let dates = Self.advanceDates(next: next, advanceDays: Self.globalAdvanceDays(), now: Date())
            for (i, date) in dates.enumerated() {
                await scheduleSingle(
                    at: date,
                    reminderId: r.id,
                    title: r.title,
                    body: String(localized: "notif_advance_body"),
                    identifierSuffix: "advance-\(i)"
                )
            }
        }
    }

    private func scheduleSingle(at date: Date, reminderId: UUID, title: String, body: String, identifierSuffix: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let comps = Calendar(identifier: .gregorian)
            .dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let id = "\(reminderId.uuidString)-\(identifierSuffix)"
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        do {
            try await center.add(request)
        } catch {
            // 静默失败 — 通知失败不要影响主流程
        }
    }

    private func bodyFor(_ r: Reminder) -> String {
        switch r.type {
        case .once:        return String(localized: "notif_body_once")
        case .anniversary: return String(localized: "notif_body_anniv")
        }
    }

    /// 取消某条 reminder 的所有相关通知（main + advance）
    func cancel(reminderId: UUID) async {
        let pending = await center.pendingNotificationRequests()
        let toCancel = pending
            .filter { $0.identifier.hasPrefix(reminderId.uuidString) }
            .map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: toCancel)
    }

    func cancelAll() async {
        center.removeAllPendingNotificationRequests()
    }

    /// 启动时调用：把现有所有 reminder 重新调度一遍（清空旧 + 重新排）
    func rescheduleAll(reminders: [Reminder]) async {
        await cancelAll()
        for r in reminders {
            await schedule(r)
        }
    }
}
