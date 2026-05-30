import SwiftUI

struct ComposeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.default.rawValue
    @State private var vm: ComposeViewModel?
    @State private var titleHasError = false

    /// 编辑目标：nil 为新建，非 nil 为编辑（Phase 5 接入真实编辑逻辑）。
    let editing: Reminder?

    /// 新建 / 编辑双入口。Phase 5 前 editing 仅占位，不参与 vm 初始化。
    init(editing: Reminder? = nil) {
        self.editing = editing
    }

    private var theme: ThemePalette {
        ThemePalette(rawValue: themeRaw) ?? .default
    }

    var body: some View {
        ZStack {
            ColorTokens.scaffold.ignoresSafeArea()
            VStack(spacing: 16) {
                Capsule()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 40, height: 5)
                    .padding(.top, 12)

                Text("compose_title")
                    .font(.system(size: 18, weight: .semibold))
                    .padding(.bottom, 4)

                titleField

                typeSwitch
                dateSection

                if vm?.type == .anniversary {
                    calendarSwitch
                    advanceDaysToggle
                }

                Spacer()
                cta
            }
        }
        .task {
            if vm == nil {
                let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
                vm = ComposeViewModel(
                    repo: ReminderRepository(context: context),
                    scheduler: scheduler
                )
            }
        }
    }

    @ViewBuilder private var titleField: some View {
        if let vm = vm {
            TextField("compose_placeholder", text: Binding(
                get: { vm.title },
                set: { newValue in
                    vm.title = newValue
                    if titleHasError && !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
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
                    .stroke(titleHasError ? Color.red.opacity(0.6) : Color.clear, lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 24)
        }
    }

    @ViewBuilder private var typeSwitch: some View {
        if let vm = vm {
            HStack(spacing: 4) {
                option(String(localized: "compose_type_once"), isOn: vm.type == .once) { vm.type = .once }
                option(String(localized: "compose_type_anniv"), isOn: vm.type == .anniversary) { vm.type = .anniversary }
            }
            .padding(4)
            .background(ColorTokens.card)
            .clipShape(Capsule())
            .padding(.horizontal, 24)
        }
    }

    private func option(_ text: String, isOn: Bool, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundStyle(isOn ? .white : ColorTokens.textSecondary)
                .background(isOn ? theme.primary : Color.clear)
                .clipShape(Capsule())
        }
    }

    @ViewBuilder private var dateSection: some View {
        if let vm = vm {
            DatePicker(
                String(localized: "compose_when"),
                selection: Binding(get: { vm.dueDate }, set: { vm.dueDate = $0 }),
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.compact)
            .padding(.horizontal, 24)
        }
    }

    @ViewBuilder private var calendarSwitch: some View {
        if let vm = vm {
            Picker(String(localized: "compose_calendar"), selection: Binding(
                get: { vm.calendarKind },
                set: { vm.calendarKind = $0 }
            )) {
                Text("compose_calendar_gregorian").tag(CalendarKind.gregorian)
                Text("compose_calendar_lunar").tag(CalendarKind.lunar)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 24)
        }
    }

    @ViewBuilder private var advanceDaysToggle: some View {
        if let vm = vm {
            Toggle(String(localized: "compose_advance_3days"), isOn: Binding(
                get: { vm.notifyAdvanceDays == 3 },
                set: { vm.notifyAdvanceDays = $0 ? 3 : 0 }
            ))
            .tint(ColorTokens.success)
            .padding(.horizontal, 24)
        }
    }

    private var cta: some View {
        Button(action: save) {
            Text("compose_cta")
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
        .padding(.bottom, 24)
    }

    private func save() {
        guard let vm = vm else { return }
        do {
            try vm.save()
            dismiss()
        } catch {
            titleHasError = true
        }
    }
}

#Preview {
    ComposeSheet()
}
