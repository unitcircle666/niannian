import SwiftUI

struct GuidePage<Hero: View>: View {
    let titleKey: LocalizedStringKey
    let subtitleKey: LocalizedStringKey
    let lottieAsset: String
    @ViewBuilder let fallbackHero: () -> Hero

    var body: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 24)
            LottieHeroView(assetName: lottieAsset, fallback: fallbackHero)
                .frame(maxWidth: 260, maxHeight: 260)
            VStack(spacing: 12) {
                Text(titleKey)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.center)
                Text(subtitleKey)
                    .font(.system(size: 16))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.horizontal, 40)
            Spacer()
        }
    }
}
