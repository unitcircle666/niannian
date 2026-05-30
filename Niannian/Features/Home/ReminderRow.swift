import SwiftUI

/// 一次性任务行（纯展示）。完成圈点击只回调，确认/删除逻辑在 HomeView。
struct ReminderRow: View {
    let reminder: Reminder
    let onTapCheck: () -> Void
    let theme: ThemePalette

    var body: some View {
        HStack(spacing: 14) {
            Button(action: onTapCheck) {
                Circle()
                    .strokeBorder(ColorTokens.textDisabled, lineWidth: 1.5)
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                Text(timeLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.primaryDeep)
                Text(reminder.title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(ColorTokens.textPrimary)
            }
            Spacer()
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    /// 任务时间的本地化文案（ahmm）。
    private var timeLabel: String {
        let f = DateFormatter()
        f.locale = LocalizationManager.shared.locale
        f.setLocalizedDateFormatFromTemplate("ahmm")
        return f.string(from: reminder.dueDate)
    }
}

#Preview {
    VStack {
        ReminderRow(
            reminder: Reminder(title: "交资料给王老师", type: .once, dueDate: Date(), calendarKind: .gregorian),
            onTapCheck: {},
            theme: .slate
        )
    }
    .background(ColorTokens.scaffold)
}
