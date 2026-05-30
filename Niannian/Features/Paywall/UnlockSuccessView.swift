import SwiftUI

/// 购买解锁成功的庆祝反馈屏。
/// 出现时触发 success 震动 + 解锁音，给用户正向情绪反馈。
/// 由 PaywallView 通过 fullScreenCover 呈现，完成后回调 onDone 关闭 Paywall。
struct UnlockSuccessView: View {
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    let onDone: () -> Void

    /// 当前主题，用于底部 CTA 渐变色。
    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [ColorTokens.success.opacity(0.3), ColorTokens.scaffold],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                Spacer()

                /// success-circle 图标：中性主题下用绿色调，与 ColorTokens.success 一致。
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(ColorTokens.success)

                Text(loc("unlock_success_title"))
                    .font(.system(size: 24, weight: .bold))

                Text(loc("unlock_success_subtitle"))
                    .font(.system(size: 14))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                Spacer()

                /// 完成按钮：跟随主题渐变色，点击后同时关闭成功屏与 Paywall。
                Button(action: onDone) {
                    Text(loc("unlock_success_cta"))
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
        }
        .onAppear {
            /// 进场即触发：success 震动 + 解锁音；跟随系统静音键（AVAudioSession.ambient）。
            Haptic.fire(.success)
            SoundPlayer.shared.play(.unlock)
        }
    }
}
