import SwiftUI

struct EmptyStateView: View {
    let theme: ThemePalette

    var body: some View {
        VStack(spacing: 24) {
            Circle()
                .fill(LinearGradient(
                    colors: [theme.primary.opacity(0.35), theme.primary.opacity(0.15)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .frame(width: 140, height: 140)
                .overlay(symbol)
            Text(loc("home_empty_line1"))
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(ColorTokens.textPrimary)
            Text(loc("home_empty_line2"))
                .font(.system(size: 14))
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
        .padding(.horizontal, 32)
    }

    @ViewBuilder private var symbol: some View {
        if theme.isDecorative {
            Text("🌷").font(.system(size: 64))
        } else {
            Image(systemName: "tray")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(theme.primaryDeep)
        }
    }
}

#Preview { EmptyStateView(theme: .slate).background(ColorTokens.scaffold) }
