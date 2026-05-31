import Foundation
import Observation

/// Compose 层的业务错误。
enum ComposeError: Error, Equatable { case emptyTitle, pastTime }

/// 新建 / 编辑提醒的视图模型。editing 非 nil 时为编辑态（预填 + 原地更新）。
/// notifyAdvanceDays 一律写 0；提前提醒已改为全局设置，不由单条提醒存储。
@MainActor
@Observable
final class ComposeViewModel {
    private let repo: ReminderRepository
    private let scheduler: NotificationScheduler?
    /// 当前编辑的 Reminder；nil 表示新建模式。
    private let editing: Reminder?
    /// 注入的「现在」，供保存时校验过去时间用；默认系统时钟。
    private let now: () -> Date

    var title: String = ""
    var type: ReminderType = .once
    var dueDate: Date
    var calendarKind: CalendarKind = .gregorian
    /// 纪念日类型；once 模式下保存时强制覆写为 .other。
    var category: AnniversaryCategory = .birthday

    /// 一次性任务的最早可选时间（DatePicker 下限）。纪念日不受此约束，可任意时间。
    /// 取「构造时刻」与「打开时已有 dueDate」较早者：既阻止新建/未来提醒选到过去，
    /// 又不把已过期提醒强行抬到未来。
    let onceLowerBound: Date

    /// 标题最大长度（前端 + 后端双层约束）。
    static let maxTitleLength = 30

    /// 是否为编辑模式（供视图区分新建/编辑标题与操作）。
    var isEditing: Bool { editing != nil }

    /// 构造器。editing 非 nil 时预填已有 Reminder 字段。
    /// now 注入便于单测固定时间；新建态默认时间为当前时间 + 1 小时，避免用户未改时间直接保存落到过去。
    init(repo: ReminderRepository, scheduler: NotificationScheduler? = nil, editing: Reminder? = nil,
         now: @escaping () -> Date = { Date() }) {
        self.repo = repo
        self.scheduler = scheduler
        self.editing = editing
        self.now = now
        let nowValue = now()
        dueDate = nowValue.addingTimeInterval(3600)
        onceLowerBound = min(nowValue, editing?.dueDate ?? nowValue)
        if let e = editing {
            title = e.title
            type = e.type
            dueDate = e.dueDate
            calendarKind = e.calendarKind
            category = e.category
        }
    }

    /// 新建或更新提醒。
    /// once 类型强制 calendarKind=.gregorian、category=.other。
    /// notifyAdvanceDays 一律写 0（提前提醒已改全局设置）。
    /// 标题为空时抛 ComposeError.emptyTitle；新建一次性任务时间早于现在则抛 ComposeError.pastTime。
    func save() throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ComposeError.emptyTitle }
        // 仅「新建的一次性任务」拦截过去时间（面板长开导致时间流逝时兜底）。
        // 编辑态不拦：允许编辑已过期任务、不强行抬高其时间。
        if editing == nil && type == .once && dueDate < now() { throw ComposeError.pastTime }
        let finalTitle = String(trimmed.prefix(Self.maxTitleLength))
        let kind: CalendarKind = type == .anniversary ? calendarKind : .gregorian
        let cat: AnniversaryCategory = type == .anniversary ? category : .other
        if let e = editing {
            try repo.update(e) { r in
                r.title = finalTitle
                r.type = type
                r.dueDate = dueDate
                r.calendarKind = kind
                r.category = cat
            }
            if let scheduler { Task { await scheduler.schedule(e) } }
        } else {
            let r = try repo.create(
                title: finalTitle,
                type: type,
                dueDate: dueDate,
                calendarKind: kind,
                category: cat,
                notifyAdvanceDays: 0
            )
            if let scheduler { Task { await scheduler.schedule(r) } }
        }
    }

    /// 删除当前编辑的提醒（编辑态底部"删除"按钮用）。
    /// 新建模式下调用为空操作。无回收站（见 CLAUDE.md 核心哲学）。
    func delete() throws {
        guard let e = editing else { return }
        let id = e.id
        try repo.delete(e)
        if let scheduler { Task { await scheduler.cancel(reminderId: id) } }
    }
}
