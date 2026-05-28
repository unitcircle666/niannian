import SwiftUI

struct AnniversaryRow: View {
    let reminder: Reminder
    let nextOccurrence: Date
    let daysUntil: Int

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white.opacity(0.72))
                    .frame(width: 44, height: 44)
                Text("🎂").font(.system(size: 24))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(reminder.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x6B3848))
                HStack(spacing: 6) {
                    if reminder.calendarKind == .lunar {
                        Text("compose_label_lunar")
                            .font(.system(size: 11))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 1)
                            .background(.white.opacity(0.8))
                            .clipShape(Capsule())
                            .foregroundStyle(Color(hex: 0xB58E4D))
                    }
                    Text(dateLabel)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(ColorTokens.birthdayInk)
                }
            }
            Spacer()
            VStack(spacing: 2) {
                Text("\(daysUntil)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: 0x6B3848))
                Text("reminder_anniv_days_unit")
                    .font(.system(size: 11))
                    .foregroundStyle(ColorTokens.birthdayInk)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(
            LinearGradient(
                colors: [Color(hex: 0xFBE6E8), ColorTokens.birthdayBg],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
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
        daysUntil: 5
    )
    .background(ColorTokens.scaffold)
}
