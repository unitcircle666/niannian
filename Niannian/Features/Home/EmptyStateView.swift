import SwiftUI

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 24) {
            Circle()
                .fill(LinearGradient(
                    colors: [ColorTokens.birthdayBg, Color(hex: 0xFBE6E8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .frame(width: 140, height: 140)
                .overlay(Text("🌷").font(.system(size: 64)))
            Text("home_empty_line1")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(ColorTokens.textPrimary)
            Text("home_empty_line2")
                .font(.system(size: 14))
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
        .padding(.horizontal, 32)
    }
}

#Preview { EmptyStateView().background(ColorTokens.scaffold) }
