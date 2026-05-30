import SwiftUI
import SwiftData

/// 纪念日列表二级页：展示全部纪念日（首页只露临近）。点开编辑，左滑删除，顶部新增。
struct AnniversaryListView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Reminder> { $0.typeRaw == "anniversary" }, sort: \Reminder.dueDate)
    private var anniversaries: [Reminder]
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @AppStorage(AppSettings.skipDeleteConfirmKey) private var skipDeleteConfirm: Bool = false
    @State private var showingCompose = false
    @State private var editing: Reminder?
    @State private var pendingDelete: Reminder?
    @State private var dontAskAgain = false

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }
    private let calc = NextOccurrenceCalculator(converter: LunarConverter())

    var body: some View {
        ZStack {
            ColorTokens.scaffold.ignoresSafeArea()
            if anniversaries.isEmpty { emptyState } else { list }
            deleteOverlay
        }
        .navigationTitle(Text(loc("anniv_list_title")))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showingCompose = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showingCompose) { ComposeSheet().presentationDetents([.medium, .large]) }
        .sheet(item: $editing) { r in ComposeSheet(editing: r).presentationDetents([.medium, .large]) }
    }

    /// 全部纪念日行列表。
    private var list: some View {
        List {
            ForEach(anniversaries) { r in
                let next = calc.next(after: Date(), dueDate: r.dueDate, type: .anniversary, calendarKind: r.calendarKind) ?? r.dueDate
                let days = DaysUntil.days(from: Date(), to: next)
                AnniversaryRow(reminder: r, nextOccurrence: next, daysUntil: days, isNear: days <= advanceDays, theme: theme)
                    .contentShape(Rectangle())
                    .onTapGesture { editing = r }
                    .listRowBackground(Color.clear).listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) { requestDelete(r) } label: { Label(loc("confirm_delete"), systemImage: "trash") }
                    }
            }
        }
        .listStyle(.plain).scrollContentBackground(.hidden)
    }

    /// 无纪念日时的空状态提示。
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "gift").font(.system(size: 52, weight: .light)).foregroundStyle(theme.primaryDeep)
            Text(loc("anniv_list_empty")).font(.system(size: 15)).foregroundStyle(ColorTokens.textSecondary)
        }
    }

    /// 删除确认弹窗覆盖层。
    @ViewBuilder private var deleteOverlay: some View {
        if let r = pendingDelete {
            ConfirmDialog(iconName: "trash", title: loc("confirm_delete_title"), message: loc("confirm_delete_msg"),
                          confirmText: loc("confirm_delete"), isDestructive: true, theme: theme, dontAskAgain: $dontAskAgain,
                          onCancel: { pendingDelete = nil },
                          onConfirm: { if dontAskAgain { skipDeleteConfirm = true }; commitDelete(r) })
        }
    }

    /// 根据 skipDeleteConfirm 决定直接删除或弹确认。
    private func requestDelete(_ r: Reminder) {
        if skipDeleteConfirm { commitDelete(r) } else { dontAskAgain = false; pendingDelete = r }
    }

    /// 硬删除 + 取消通知。无回收站（见 CLAUDE.md 核心哲学）。
    private func commitDelete(_ r: Reminder) {
        pendingDelete = nil
        Haptic.fire(.soft); SoundPlayer.shared.play(.delete)
        let id = r.id
        try? ReminderRepository(context: context).delete(r)
        Task { await NotificationScheduler(calculator: calc).cancel(reminderId: id) }
    }
}
