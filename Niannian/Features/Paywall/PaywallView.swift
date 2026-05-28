import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var purchasing = false
    @State private var purchaseFailed = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [ThemePalette.pink.primary.opacity(0.3), ColorTokens.scaffold],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer().frame(height: 40)

                Image(systemName: "heart.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(ThemePalette.pink.primaryDeep)

                VStack(spacing: 8) {
                    Text("paywall_title")
                        .font(.system(size: 24, weight: .bold))
                    Text("paywall_subtitle")
                        .font(.system(size: 14))
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                VStack(alignment: .leading, spacing: 14) {
                    feature(emoji: "🎨", text: String(localized: "paywall_feature_themes"))
                    feature(emoji: "🎵", text: String(localized: "paywall_feature_sounds"))
                    feature(emoji: "💾", text: String(localized: "paywall_feature_updates"))
                    feature(emoji: "☁️", text: String(localized: "paywall_feature_privacy"))
                }
                .padding(.horizontal, 32)

                Spacer()

                if purchaseFailed {
                    Text("paywall_failed")
                        .font(.system(size: 13))
                        .foregroundStyle(.red)
                        .padding(.bottom, 4)
                }

                Button {
                    Task { await tap() }
                } label: {
                    Text(purchasing ? String(localized: "paywall_cta_processing") : priceLabel)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            LinearGradient(
                                colors: [ThemePalette.pink.primary, ThemePalette.pink.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(Capsule())
                }
                .disabled(purchasing)
                .padding(.horizontal, 24)

                Button(String(localized: "paywall_restore")) {
                    Task { await PurchaseService.shared.restore() }
                }
                .font(.system(size: 13))
                .foregroundStyle(ColorTokens.textSecondary)
                .padding(.bottom, 24)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .padding(20)
            }
        }
    }

    private var priceLabel: String {
        if let displayPrice = PurchaseService.shared.product?.displayPrice {
            return String(format: String(localized: "paywall_cta_format"), displayPrice)
        }
        return String(localized: "paywall_cta_default")
    }

    private func feature(emoji: String, text: String) -> some View {
        HStack(spacing: 12) {
            Text(emoji).font(.system(size: 22))
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(ColorTokens.textPrimary)
            Spacer()
        }
    }

    private func tap() async {
        purchasing = true
        purchaseFailed = false
        let ok = await PurchaseService.shared.purchase()
        purchasing = false
        if ok {
            dismiss()
        } else {
            purchaseFailed = true
        }
    }
}
