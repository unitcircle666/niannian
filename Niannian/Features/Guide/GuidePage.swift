import SwiftUI

struct GuidePage<Hero: View>: View {
    let titleKey: String
    let subtitleKey: String
    @ViewBuilder let hero: () -> Hero

    var body: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 24)
            hero()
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
