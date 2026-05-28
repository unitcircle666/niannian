import Foundation
import UserNotifications

@MainActor
final class NotificationScheduler {
    private let calculator: NextOccurrenceCalculator
    private let center = UNUserNotificationCenter.current()

    init(calculator: NextOccurrenceCalculator) {
        self.calculator = calculator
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

        // 提前 N 天提醒（仅年度纪念日且 notifyAdvanceDays > 0）
        if r.type == .anniversary && r.notifyAdvanceDays > 0 {
            if let advanceDate = Calendar(identifier: .gregorian)
                .date(byAdding: .day, value: -r.notifyAdvanceDays, to: next),
               advanceDate > Date() {
                await scheduleSingle(
                    at: advanceDate,
                    reminderId: r.id,
                    title: String(format: String(localized: "notif_advance_title_fmt"), r.title, r.notifyAdvanceDays),
                    body: String(localized: "notif_advance_body"),
                    identifierSuffix: "advance"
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
