import SwiftUI

struct AnniversaryRow: View {
    let reminder: Reminder
    let nextOccurrence: Date
    let daysUntil: Int
    let theme: ThemePalette

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white.opacity(0.72))
                    .frame(width: 44, height: 44)
                badge
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(reminder.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ColorTokens.textPrimary)
                HStack(spacing: 6) {
                    if reminder.calendarKind == .lunar {
                        Text("compose_label_lunar")
                            .font(.system(size: 11))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 1)
                            .background(.white.opacity(0.8))
                            .clipShape(Capsule())
                            .foregroundStyle(theme.primaryDeep)
                    }
                    Text(dateLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(theme.primaryDeep)
                }
            }
            Spacer()
            VStack(spacing: 2) {
                Text("\(daysUntil)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.primaryDeep)
                Text("reminder_anniv_days_unit")
                    .font(.system(size: 11))
                    .foregroundStyle(theme.primaryDeep)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(
            LinearGradient(
                colors: [theme.primary.opacity(0.30), theme.primary.opacity(0.16)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }

    /// 装饰主题 → 🎂；中性主题 → SF Symbol 礼物图标，保留纪念日的区分度。
    @ViewBuilder private var badge: some View {
        if theme.isDecorative {
            Text("🎂").font(.system(size: 24))
        } else {
            Image(systemName: "gift")
                .font(.system(size: 20))
                .foregroundStyle(theme.primaryDeep)
        }
    }

    private var dateLabel: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMMMd")
        f.locale = Locale.current
        return f.string(from: nextOccurrence)
    }
}

#Preview {
    AnniversaryRow(
        reminder: Reminder(title: "妈妈生日", type: .anniversary, dueDate: Date(), calendarKind: .lunar),
        nextOccurrence: Date().addingTimeInterval(86400 * 5),
        daysUntil: 5,
        theme: .slate
    )
    .background(ColorTokens.scaffold)
}
