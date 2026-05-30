import SwiftUI

/// 新建 / 编辑提醒底部 sheet。editing 非 nil 为编辑态（预填 + 可删除）。
/// HomeView 通过 ComposeSheet() 和 ComposeSheet(editing: r) 两种方式调用。
struct ComposeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage(AppSettings.annivIntroSeenKey) private var annivIntroSeen: Bool = false
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @AppStorage(AppSettings.skipDeleteConfirmKey) private var skipDeleteConfirm: Bool = false

    @State private var vm: ComposeViewModel?
    @State private var titleHasError = false
    @State private var showingIntro = false
    @State private var showingDeleteConfirm = false
    @State private var dontAskAgain = false

    /// 编辑目标；nil 为新建，非 nil 为编辑（预填既有字段）。
    let editing: Reminder?

    /// 新建 / 编辑双入口。editing 默认 nil 保持 HomeView 的无参调用兼容。
    init(editing: Reminder? = nil) { self.editing = editing }

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ZStack {
            ColorTokens.scaffold.ignoresSafeArea()
            VStack(spacing: 16) {
                Capsule()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 40, height: 5)
                    .padding(.top, 12)
                Text(editing == nil ? "compose_title" : "compose_title_edit")
                    .font(.system(size: 18, weight: .semibold))
                    .padding(.bottom, 4)
                titleField
                typeSwitch
                dateSection
                if vm?.type == .anniversary {
                    categoryPicker
                    calendarSwitch
                }
                Spacer()
                cta
                if editing != nil { deleteButton }
            }
            deleteConfirmOverlay
        }
        .sheet(isPresented: $showingIntro) {
            AnniversaryIntroSheet(advanceDays: advanceDays, theme: theme,
                                  onConfirm: { annivIntroSeen = true; showingIntro = false })
                .presentationDetents([.medium])
        }
        .task {
            if vm == nil {
                let scheduler = NotificationScheduler(
                    calculator: NextOccurrenceCalculator(converter: LunarConverter())
                )
                vm = ComposeViewModel(
                    repo: ReminderRepository(context: context),
                    scheduler: scheduler,
                    editing: editing
                )
            }
        }
    }

    /// 标题输入框，错误态显示红框。
    @ViewBuilder private var titleField: some View {
        if let vm {
            TextField(loc("compose_placeholder"), text: Binding(
                get: { vm.title },
                set: { v in
                    vm.title = v
                    if titleHasError && !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        titleHasError = false
                    }
                }
            ))
            .font(.system(size: 17))
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(ColorTokens.card)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(titleHasError ? Color.red.opacity(0.6) : .clear, lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 24)
        }
    }

    /// 一次性 / 纪念日切换器。首次切至纪念日时弹说明（新建模式）。
    @ViewBuilder private var typeSwitch: some View {
        if let vm {
            HStack(spacing: 4) {
                option(loc("compose_type_once"), isOn: vm.type == .once) {
                    vm.type = .once
                }
                option(loc("compose_type_anniv"), isOn: vm.type == .anniversary) {
                    if !annivIntroSeen && editing == nil { showingIntro = true }
                    vm.type = .anniversary
                }
            }
            .padding(4)
            .background(ColorTokens.card)
            .clipShape(Capsule())
            .padding(.horizontal, 24)
        }
    }

    /// 构造单个选项胶囊按钮。
    private func option(_ text: String, isOn: Bool, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundStyle(isOn ? .white : ColorTokens.textSecondary)
                .background(isOn ? theme.primary : .clear)
                .clipShape(Capsule())
        }
    }

    /// 日期时间选择器（所有类型均显示）。
    @ViewBuilder private var dateSection: some View {
        if let vm {
            DatePicker(
                "compose_when",
                selection: Binding(get: { vm.dueDate }, set: { vm.dueDate = $0 }),
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.compact)
            .padding(.horizontal, 24)
        }
    }

    /// 纪念日类型三选：生日 / 结婚纪念日 / 其他，各配 SF Symbol 图标。
    /// 仅 anniversary 类型时显示。
    @ViewBuilder private var categoryPicker: some View {
        if let vm {
            HStack(spacing: 8) {
                ForEach(AnniversaryCategory.allCases, id: \.self) { c in
                    Button { vm.category = c } label: {
                        VStack(spacing: 6) {
                            Image(systemName: c.iconName).font(.system(size: 20))
                            Text(c.displayName).font(.system(size: 12))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(vm.category == c ? theme.primaryDeep : ColorTokens.textSecondary)
                        .background(vm.category == c ? theme.primary.opacity(0.12) : ColorTokens.card)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(vm.category == c ? theme.primary : .clear, lineWidth: 1.5)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    /// 农历/公历切换，仅纪念日类型时显示。
    @ViewBuilder private var calendarSwitch: some View {
        if let vm {
            Picker(
                "compose_calendar",
                selection: Binding(get: { vm.calendarKind }, set: { vm.calendarKind = $0 })
            ) {
                Text(loc("compose_calendar_gregorian")).tag(CalendarKind.gregorian)
                Text(loc("compose_calendar_lunar")).tag(CalendarKind.lunar)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 24)
        }
    }

    /// 主操作按钮：新建时"保存"，编辑时"更新"。
    private var cta: some View {
        Button(action: save) {
            Text(editing == nil ? "compose_cta" : "compose_cta_edit")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(
                        colors: [theme.primary, theme.primaryDeep],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(Capsule())
                .shadow(color: theme.primaryDeep.opacity(0.3), radius: 12, y: 6)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, editing == nil ? 24 : 8)
    }

    /// 编辑模式底部删除按钮，触发二次确认（除非已勾"不再提示"）。
    private var deleteButton: some View {
        Button {
            if skipDeleteConfirm { performDelete() } else { dontAskAgain = false; showingDeleteConfirm = true }
        } label: {
            Label(loc("compose_delete"), systemImage: "trash")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ColorTokens.danger)
        }
        .padding(.bottom, 20)
    }

    /// 删除二次确认弹窗覆盖层。
    @ViewBuilder private var deleteConfirmOverlay: some View {
        if showingDeleteConfirm {
            ConfirmDialog(
                iconName: "trash",
                title: loc("confirm_delete_title"),
                message: loc("confirm_delete_msg"),
                confirmText: loc("confirm_delete"),
                isDestructive: true,
                theme: theme,
                dontAskAgain: $dontAskAgain,
                onCancel: { showingDeleteConfirm = false },
                onConfirm: {
                    if dontAskAgain { skipDeleteConfirm = true }
                    performDelete()
                }
            )
        }
    }

    /// 保存：验证标题 -> 写入 -> 震动 + 音效 -> dismiss。
    private func save() {
        guard let vm else { return }
        do {
            try vm.save()
            Haptic.fire(.light)
            SoundPlayer.shared.play(.create)
            dismiss()
        } catch {
            titleHasError = true
        }
    }

    /// 执行删除：震动 + 音效 -> vm.delete -> dismiss。
    private func performDelete() {
        Haptic.fire(.soft)
        SoundPlayer.shared.play(.delete)
        try? vm?.delete()
        dismiss()
    }
}

#Preview {
    ComposeSheet()
}
