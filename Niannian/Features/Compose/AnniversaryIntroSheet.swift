import SwiftUI

/// 首次建纪念日的哲学说明弹窗：不会被完成销毁 / 不占首页 / 提前规则。
/// 用户确认后写入 AppStorage，后续不再弹出。
struct AnniversaryIntroSheet: View {
    /// 当前全局提前提醒天数，用于在说明中告知用户具体配置。
    let advanceDays: Int
    let theme: ThemePalette
    /// 用户点击"知道了"后的回调。
    let onConfirm: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "gift")
                .font(.system(size: 40))
                .foregroundStyle(theme.primaryDeep)
                .padding(.top, 28)
            Text("anniv_intro_title")
                .font(.system(size: 20, weight: .bold))
            VStack(alignment: .leading, spacing: 14) {
                line("anniv_intro_p1")
                line("anniv_intro_p2")
                Text(String(format: String(localized: "anniv_intro_p3_fmt"), advanceDays))
                    .font(.system(size: 14))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .lineSpacing(3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            Spacer()
            Button(action: onConfirm) {
                Text("anniv_intro_ok")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: [theme.primary, theme.primaryDeep],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .background(ColorTokens.scaffold)
    }

    /// 渲染一段说明文字（统一字体与颜色）。
    private func line(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .font(.system(size: 14))
            .foregroundStyle(ColorTokens.textSecondary)
            .lineSpacing(3)
    }
}
