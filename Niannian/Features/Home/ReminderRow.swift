import SwiftUI

struct ReminderRow: View {
    let reminder: Reminder
    let onComplete: () -> Void
    let theme: ThemePalette

    @State private var isCompleting = false

    var body: some View {
        HStack(spacing: 14) {
            CircleCheck(isFilled: isCompleting)
                .onTapGesture {
                    guard !isCompleting else { return }
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                        isCompleting = true
                    }
                    Task {
                        try? await Task.sleep(nanoseconds: 600_000_000)
                        await MainActor.run { onComplete() }
                    }
                }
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
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .opacity(isCompleting ? 0 : 1)
        .scaleEffect(isCompleting ? 0.85 : 1)
        .offset(y: isCompleting ? 20 : 0)
    }

    private var timeLabel: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("ahmm")
        f.locale = Locale.current
        return f.string(from: reminder.dueDate)
    }
}

private struct CircleCheck: View {
    let isFilled: Bool
    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(ColorTokens.textDisabled, lineWidth: 1.5)
                .frame(width: 22, height: 22)
            if isFilled {
                Circle().fill(ColorTokens.success).frame(width: 22, height: 22)
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
    }
}

#Preview {
    VStack {
        ReminderRow(
            reminder: {
                let r = Reminder(title: "交资料给王老师", type: .once, dueDate: Date(), calendarKind: .gregorian)
                return r
            }(),
            onComplete: {},
            theme: .slate
        )
    }
    .background(ColorTokens.scaffold)
}
