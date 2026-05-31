import SwiftUI

/// 纪念日行：按类型显示矢量图标，临近窗口内加 glow 描边与"将至"标签。
/// 完成/编辑由父视图触发；本视图只负责展示。
struct AnniversaryRow: View {
    let reminder: Reminder
    let nextOccurrence: Date
    let daysUntil: Int
    let isNear: Bool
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
                HStack(spacing: 8) {
                    Text(reminder.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(2)
                        .truncationMode(.tail)
                    if isNear { nearbyTag }
                }
                HStack(spacing: 6) {
                    if reminder.calendarKind == .lunar {
                        Text(loc("compose_label_lunar"))
                            .font(.system(size: 11))
                            .padding(.horizontal, 8).padding(.vertical, 1)
                            .background(.white.opacity(0.8)).clipShape(Capsule())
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
                Text(loc("reminder_anniv_days_unit"))
                    .font(.system(size: 11))
                    .foregroundStyle(theme.primaryDeep)
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 16)
        .background(
            LinearGradient(colors: [theme.primary.opacity(0.30), theme.primary.opacity(0.16)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            if isNear {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(theme.primary, lineWidth: 1.5)
            }
        }
    }

    /// 装饰主题 🎂；中性主题按类型用 SF Symbol（生日 gift / 结婚 heart / 其他 calendar）。
    @ViewBuilder private var badge: some View {
        if theme.isDecorative {
            Text("🎂").font(.system(size: 24))
        } else {
            Image(systemName: reminder.category.iconName)
                .font(.system(size: 20))
                .foregroundStyle(theme.primaryDeep)
        }
    }

    /// "将至"胶囊：临近窗口内的纪念日强调用。
    private var nearbyTag: some View {
        HStack(spacing: 3) {
            Image(systemName: "bell").font(.system(size: 9))
            Text(loc("reminder_anniv_soon")).font(.system(size: 11, weight: .medium))
        }
        .foregroundStyle(theme.primaryDeep)
        .padding(.horizontal, 8).padding(.vertical, 1)
        .background(.white.opacity(0.7)).clipShape(Capsule())
    }

    /// 下一次发生的日期文案。
    /// 公历项：本地化公历日（MMMMd）。
    /// 农历项（zh/ko）：「农历串 · 公历落点」，如「六月初四 · 7月8日」。
    /// 农历项在非 zh/ko 语言下（历史 / 导入数据）：回退只显公历落点。
    private var dateLabel: String {
        let f = DateFormatter()
        f.locale = LocalizationManager.shared.locale
        f.setLocalizedDateFormatFromTemplate("MMMMd")
        let gregorian = f.string(from: nextOccurrence)
        guard reminder.calendarKind == .lunar else { return gregorian }
        let lunar = LunarConverter().toLunar(nextOccurrence)
        guard let lunarStr = LunarFormatter().string(for: lunar,
                                                      language: LocalizationManager.shared.language) else {
            return gregorian
        }
        return "\(lunarStr) · \(gregorian)"
    }
}

#Preview {
    AnniversaryRow(
        reminder: Reminder(title: "妈妈生日", type: .anniversary, dueDate: Date(), calendarKind: .lunar),
        nextOccurrence: Date().addingTimeInterval(86400 * 5),
        daysUntil: 5,
        isNear: true,
        theme: .slate
    )
    .background(ColorTokens.scaffold)
}
