import SwiftUI
import SwiftData

/// 主页：一次性任务 + 临近纪念日，按时间分组。List 提供原生右滑删除。
/// 完成与删除均走二次确认（可"不再提示"），确认后硬删除（见「完成即销毁」）。
struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Reminder.dueDate, order: .forward) private var reminders: [Reminder]
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage(AppSettings.hapticKey) private var hapticEnabled: Bool = true
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @AppStorage(AppSettings.skipCompleteConfirmKey) private var skipCompleteConfirm: Bool = false
    @AppStorage(AppSettings.skipDeleteConfirmKey) private var skipDeleteConfirm: Bool = false

    @State private var showingCompose = false
    @State private var editingReminder: Reminder?
    @State private var pending: PendingAction?
    @State private var dontAskAgain = false
    @State private var confettiTrigger = 0
    @State private var toastVisible = false
    @State private var showingPaywall = false

    /// 待确认的动作（完成 / 删除某条）。
    private enum PendingAction: Identifiable {
        case complete(Reminder)
        case delete(Reminder)
        var id: String {
            switch self {
            case .complete(let r): return "c-\(r.id)"
            case .delete(let r):   return "d-\(r.id)"
            }
        }
    }

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    /// 直接从 @Query 派生的分组：按全局提前窗口过滤纪念日，数据变更时随 body 重算。
    private var grouped: [HomeSection: [Reminder]] {
        HomeViewModel.group(reminders, now: Date(), advanceDays: advanceDays,
                            calculator: NextOccurrenceCalculator(converter: LunarConverter()))
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ColorTokens.scaffold.ignoresSafeArea()
                VStack(spacing: 0) {
                    header
                    trialBanner
                    content
                }
                fab
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingCompose) { ComposeSheet().presentationDetents([.medium, .large]) }
            .sheet(item: $editingReminder) { r in ComposeSheet(editing: r).presentationDetents([.medium, .large]) }
            .navigationDestination(isPresented: $showingPaywall) { PaywallView() }
            .overlay { PetalConfetti(trigger: confettiTrigger, theme: theme) }
            .overlay(alignment: .bottom) { CompletionToast(visible: toastVisible, theme: theme).padding(.bottom, 100) }
            .overlay { confirmOverlay }
            .task { await rescheduleAllIfNeeded() }
        }
        .tint(theme.primaryDeep)
    }

    /// 启动时按当前所有 reminder 重排一次通知，确保换机/改设置后通知与数据一致。
    private func rescheduleAllIfNeeded() async {
        let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
        await scheduler.rescheduleAll(reminders: reminders)
    }

    /// 列表区：有内容渲染 List，全空渲染空态。
    @ViewBuilder private var content: some View {
        let g = grouped
        if g.values.contains(where: { !$0.isEmpty }) {
            listBody(g)
        } else {
            Spacer(); EmptyStateView(theme: theme); Spacer()
        }
    }

    /// 顶部 header：日期 + 品牌名，右上纪念日入口与设置入口。
    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(dateString).font(.system(size: 13)).foregroundStyle(ColorTokens.textSecondary).tracking(0.5)
                Text(loc("brand_name")).font(.system(size: 32, weight: .bold))
            }
            Spacer()
            HStack(spacing: 2) {
                NavigationLink { ThoughtListView() } label: {
                    Image(systemName: "bolt").font(.system(size: 21)).foregroundStyle(ColorTokens.textSecondary).padding(6)
                }
                NavigationLink { AnniversaryListView() } label: {
                    Image(systemName: "gift").font(.system(size: 21)).foregroundStyle(ColorTokens.textSecondary).padding(6)
                }
                NavigationLink { SettingsView() } label: {
                    Image(systemName: "gearshape").font(.system(size: 21)).foregroundStyle(ColorTokens.textSecondary).padding(6)
                }
            }
        }
        .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 8)
    }

    /// List 主体：按分组渲染 Section，行带右滑删除。
    private func listBody(_ g: [HomeSection: [Reminder]]) -> some View {
        List {
            ForEach(HomeSection.allCases) { section in
                if let items = g[section], !items.isEmpty {
                    Section {
                        ForEach(items) { r in row(r) }
                    } header: {
                        Text(section.titleKey)
                            .font(.system(size: 12, weight: .semibold)).tracking(1.2)
                            .foregroundStyle(section == .expired ? ColorTokens.danger : ColorTokens.textDisabled)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
    }

    /// 单行：纪念日行 tap 进编辑；一次性行完成圈点击触发完成确认。两者均支持右滑删除。
    @ViewBuilder private func row(_ r: Reminder) -> some View {
        Group {
            if r.type == .anniversary {
                let next = NextOccurrenceCalculator(converter: LunarConverter())
                    .next(after: Date(), dueDate: r.dueDate, type: .anniversary, calendarKind: r.calendarKind) ?? r.dueDate
                AnniversaryRow(reminder: r, nextOccurrence: next,
                               daysUntil: DaysUntil.days(from: Date(), to: next), isNear: true, theme: theme)
                    .contentShape(Rectangle())
                    .onTapGesture { editingReminder = r }
            } else {
                ReminderRow(reminder: r, onTapCheck: { requestComplete(r) }, theme: theme,
                            isExpired: r.type == .once && r.dueDate < Date())
                    .contentShape(Rectangle())
                    .onTapGesture { editingReminder = r }
            }
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) { requestDelete(r) } label: {
                Label(loc("confirm_delete"), systemImage: "trash")
            }
        }
    }

    /// 右下角悬浮新建按钮。
    private var fab: some View {
        FloatingAddButton(theme: theme) { showingCompose = true }
    }

    /// 二次确认弹窗叠层：根据 pending 渲染完成 / 删除确认。
    @ViewBuilder private var confirmOverlay: some View {
        if let pending {
            switch pending {
            case .complete(let r):
                ConfirmDialog(iconName: "checkmark", title: loc("confirm_complete_title"),
                              message: loc("confirm_complete_msg"), confirmText: loc("confirm_complete_ok"),
                              isDestructive: false, theme: theme, dontAskAgain: $dontAskAgain,
                              onCancel: dismissPending, onConfirm: { commitComplete(r) })
            case .delete(let r):
                ConfirmDialog(iconName: "trash", title: loc("confirm_delete_title"),
                              message: loc("confirm_delete_msg"), confirmText: loc("confirm_delete"),
                              isDestructive: true, theme: theme, dontAskAgain: $dontAskAgain,
                              onCancel: dismissPending, onConfirm: { commitDelete(r) })
            }
        }
    }

    /// 试用横幅细条：未解锁且剩余 < 7 天时，固定显示在 header 与列表之间（不覆盖列表）。
    /// 在 wrapper 内同时判定解锁与天数，避免 padding 包裹 EmptyView 时仍占空间。
    @ViewBuilder private var trialBanner: some View {
        let days = TrialState.default.remainingDays(now: Date())
        if !Entitlements.shared.isLifetimeUnlocked && days < 7 {
            TrialBanner(daysLeft: days, theme: theme, onTap: { showingPaywall = true })
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 8)
        }
    }

    // MARK: - 完成

    /// 请求完成：已勾"不再提示"直接执行，否则弹确认。
    private func requestComplete(_ r: Reminder) {
        if skipCompleteConfirm { commitComplete(r) } else { dontAskAgain = false; pending = .complete(r) }
    }

    /// 执行完成：震动 + 音效 + 庆祝叠层 + 硬删除，并按需写入"不再提示"。
    private func commitComplete(_ r: Reminder) {
        if dontAskAgain { skipCompleteConfirm = true }
        pending = nil
        if hapticEnabled { Haptic.fire(.medium) }
        SoundPlayer.shared.play(.complete)
        confettiTrigger &+= 1
        toastVisible = true
        delete(r)
        Task { try? await Task.sleep(nanoseconds: 1_500_000_000); await MainActor.run { toastVisible = false } }
    }

    // MARK: - 删除

    /// 请求删除：已勾"不再提示"直接执行，否则弹确认。
    private func requestDelete(_ r: Reminder) {
        if skipDeleteConfirm { commitDelete(r) } else { dontAskAgain = false; pending = .delete(r) }
    }

    /// 执行删除：震动 + 音效 + 硬删除，并按需写入"不再提示"。
    private func commitDelete(_ r: Reminder) {
        if dontAskAgain { skipDeleteConfirm = true }
        pending = nil
        if hapticEnabled { Haptic.fire(.soft) }
        SoundPlayer.shared.play(.delete)
        delete(r)
    }

    /// 关闭确认弹窗。
    private func dismissPending() { pending = nil }

    /// 统一硬删除 + 取消其通知。无回收站（见 CLAUDE.md 核心哲学）。
    private func delete(_ r: Reminder) {
        let id = r.id
        try? ReminderRepository(context: context).delete(r)
        Task {
            let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
            await scheduler.cancel(reminderId: id)
        }
    }

    /// 顶部日期文案（MMMdEEEE）。
    private var dateString: String {
        let f = DateFormatter()
        f.locale = LocalizationManager.shared.locale
        f.setLocalizedDateFormatFromTemplate("MMMdEEEE")
        return f.string(from: Date())
    }
}
