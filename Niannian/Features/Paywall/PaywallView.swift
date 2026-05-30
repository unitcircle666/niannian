import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.default.rawValue
    @State private var purchasing = false
    @State private var purchaseFailed = false
    @State private var showingSuccess = false

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [theme.primary.opacity(0.3), ColorTokens.scaffold],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer().frame(height: 40)

                Image(systemName: theme.isDecorative ? "heart.circle.fill" : "infinity")
                    .font(.system(size: 80))
                    .foregroundStyle(theme.primaryDeep)

                VStack(spacing: 8) {
                    Text(loc("paywall_title"))
                        .font(.system(size: 24, weight: .bold))
                    Text(loc("paywall_subtitle"))
                        .font(.system(size: 15))
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                VStack(alignment: .leading, spacing: 18) {
                    feature(icon: "paintpalette", text: loc("paywall_feature_themes"))
                    feature(icon: "arrow.up.doc", text: loc("paywall_feature_updates"))
                    feature(icon: "lock.shield", text: loc("paywall_feature_privacy"))
                }
                .padding(.horizontal, 44)

                Spacer()

                if purchaseFailed {
                    Text(loc("paywall_failed"))
                        .font(.system(size: 13))
                        .foregroundStyle(.red)
                        .padding(.bottom, 4)
                }

                Button {
                    Task { await tap() }
                } label: {
                    Text(purchasing ? loc("paywall_cta_processing") : priceLabel)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            LinearGradient(
                                colors: [theme.primary, theme.primaryDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(Capsule())
                }
                .disabled(purchasing)
                .padding(.horizontal, 24)

                Button(loc("paywall_restore")) {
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
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(ColorTokens.card)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.06), radius: 5, y: 2)
            }
            .padding(.top, 16)
            .padding(.trailing, 20)
        }
        .fullScreenCover(isPresented: $showingSuccess) {
            UnlockSuccessView(onDone: { showingSuccess = false; dismiss() })
        }
    }

    private var priceLabel: String {
        if let displayPrice = PurchaseService.shared.product?.displayPrice {
            return String(format: loc("paywall_cta_format"), displayPrice)
        }
        return loc("paywall_cta_default")
    }

    private func feature(icon: String, text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 17))
                .foregroundStyle(theme.primaryDeep)
                .frame(width: 26, height: 26)
            Text(text)
                .font(.system(size: 16))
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
            showingSuccess = true
        } else {
            purchaseFailed = true
        }
    }
}
