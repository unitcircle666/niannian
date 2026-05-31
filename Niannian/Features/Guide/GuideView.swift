import SwiftUI

struct GuideView: View {
    @AppStorage("guide.seen") private var guideSeen: Bool = false
    @AppStorage("privacy.consented") private var privacyConsented: Bool = false
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage("settings.haptic") private var hapticEnabled: Bool = true
    @State private var pageIndex: Int = 0

    private let pageCount = 3

    /// 隐私政策落地页公网地址，部署 landing/privacy.html 后替换。
    /// 占位用合法可解析 URL（.invalid 保留域），避免未替换时首启强解包崩溃；上线前必须替换为真实地址。
    private static let privacyPolicyURL = URL(string: "https://REPLACE-ME.invalid/privacy")!

    private var theme: ThemePalette {
        ThemePalette(rawValue: themeRaw) ?? .default
    }

    var body: some View {
        ZStack {
            background.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                TabView(selection: $pageIndex) {
                    GuidePage(
                        titleKey: loc("guide_page1_title"),
                        subtitleKey: loc("guide_page1_subtitle")
                    ) {
                        PhilosophyHero(theme: theme)
                    }
                    .tag(0)

                    GuidePage(
                        titleKey: loc("guide_page2_title"),
                        subtitleKey: loc("guide_page2_subtitle")
                    ) {
                        FeaturesHero(theme: theme)
                    }
                    .tag(1)

                    GuidePage(
                        titleKey: loc("guide_page3_title"),
                        subtitleKey: loc("guide_page3_subtitle")
                    ) {
                        StartHero(theme: theme)
                    }
                    .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.75), value: pageIndex)

                pageIndicator
                cta
                if pageIndex == pageCount - 1 {
                    privacyConsentCaption
                }
            }
        }
    }

    private var background: some View {
        LinearGradient(
            colors: [
                ColorTokens.scaffold,
                theme.primary.opacity(0.18),
                ColorTokens.scaffold
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private var topBar: some View {
        HStack {
            Spacer()
            if pageIndex < pageCount - 1 {
                Button(action: skipToLastPage) {
                    Text(loc("guide_skip"))
                        .font(.system(size: 15))
                        .foregroundStyle(ColorTokens.textDisabled)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .frame(height: 44)
    }

    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<pageCount, id: \.self) { i in
                Capsule()
                    .fill(i == pageIndex ? theme.primaryDeep : ColorTokens.textDisabled.opacity(0.35))
                    .frame(width: i == pageIndex ? 24 : 8, height: 8)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: pageIndex)
            }
        }
        .padding(.bottom, 24)
    }

    private var cta: some View {
        Button(action: ctaTap) {
            Text(loc(pageIndex == pageCount - 1 ? "guide_start" : "guide_next"))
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
                .shadow(color: theme.primaryDeep.opacity(0.35), radius: 14, y: 6)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 40)
    }

    /// 首启隐私同意提示：可点开隐私政策。完成引导即视为同意（finishGuide 置位）。
    private var privacyConsentCaption: some View {
        Link(destination: Self.privacyPolicyURL) {
            Text(loc("guide_privacy_consent"))
                .font(.system(size: 12))
                .foregroundStyle(ColorTokens.textDisabled)
                .underline()
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 32)
    }

    /// 跳过引导：跳到末页而非直接结束，确保用户先看到隐私同意提示再决定。
    private func skipToLastPage() {
        if hapticEnabled { Haptic.fire(.light) }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            pageIndex = pageCount - 1
        }
    }

    private func ctaTap() {
        if hapticEnabled { Haptic.fire(.light) }
        if pageIndex < pageCount - 1 {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                pageIndex += 1
            }
        } else {
            finishGuide()
        }
    }

    private func finishGuide() {
        if hapticEnabled { Haptic.fire(.success) }
        withAnimation(.easeInOut(duration: 0.35)) {
            privacyConsented = true
            guideSeen = true
        }
    }
}

#Preview {
    GuideView()
}
