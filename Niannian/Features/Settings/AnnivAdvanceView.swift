import SwiftUI
import SwiftData

/// 纪念日提前提醒设置子页（全局统一）。30 天 = 到期前每天提醒。
/// 用户切换档位后立即用当前所有 reminder 重排通知，保持调度与设置同步。
struct AnnivAdvanceView: View {
    @Environment(\.modelContext) private var context
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Text("anniv_advance_intro")
                    .font(.system(size: 13)).foregroundStyle(ColorTokens.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 28).padding(.top, 12).padding(.bottom, 4)
                ForEach(AppSettings.advanceOptions, id: \.self) { d in
                    Button { advanceDays = d } label: { row(d) }.buttonStyle(.plain)
                }
            }
            .padding(.vertical, 12)
        }
        .background(ColorTokens.scaffold)
        .navigationTitle(Text("anniv_advance_title"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: advanceDays) {
            let repo = ReminderRepository(context: context)
            Task {
                let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
                if let all = try? repo.all() { await scheduler.rescheduleAll(reminders: all) }
            }
        }
    }

    /// 单个档位行：天数标签 + 30 天的每日提醒说明 + 当前选中勾号。
    private func row(_ d: Int) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label(d)).font(.system(size: 15)).foregroundStyle(ColorTokens.textPrimary)
                if d == 30 {
                    Text("anniv_advance_daily_note").font(.system(size: 12)).foregroundStyle(ColorTokens.textDisabled)
                }
            }
            Spacer()
            if advanceDays == d {
                Image(systemName: "checkmark").foregroundStyle(theme.primaryDeep).font(.system(size: 14, weight: .semibold))
            }
        }
        .padding(18).background(ColorTokens.card).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal, 16)
    }

    /// 档位的本地化标签：0 天 = 当天，其余 = "提前 N 天" 格式字符串。
    private func label(_ d: Int) -> String {
        d == 0 ? String(localized: "anniv_advance_sameday")
               : String(format: String(localized: "anniv_advance_days_fmt"), d)
    }
}
