import SwiftUI

struct TrialBanner: View {
    let daysLeft: Int
    let onTap: () -> Void

    var body: some View {
        if daysLeft >= 7 {
            EmptyView()
        } else {
            Button(action: onTap) {
                HStack(spacing: 10) {
                    Image(systemName: daysLeft <= 0 ? "lock.fill" : "sparkles")
                        .foregroundStyle(ThemePalette.pink.primaryDeep)
                    Text(messageText(daysLeft: daysLeft))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(ColorTokens.textPrimary)
                    Spacer()
                    Text("trial_banner_cta")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ThemePalette.pink.primaryDeep)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(ThemePalette.pink.primary.opacity(0.15))
                .clipShape(Capsule())
            }
        }
    }

    private func messageText(daysLeft: Int) -> String {
        if daysLeft <= 0 {
            return String(localized: "trial_ended_message")
        }
        return String(format: String(localized: "trial_banner_format"), daysLeft)
    }
}
