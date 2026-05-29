import SwiftUI
import Lottie

/// Bundle 里有同名 .json/.lottie 时播 Lottie,否则走 fallback 的 SwiftUI 占位 hero。
/// 占位资源后期由用户拖入 Resources/Lottie/<assetName>.json 即可自动启用。
struct LottieHeroView<Fallback: View>: View {
    let assetName: String
    @ViewBuilder let fallback: () -> Fallback

    var body: some View {
        if hasAsset {
            LottieView(animation: .named(assetName))
                .playing(loopMode: .loop)
        } else {
            fallback()
        }
    }

    private var hasAsset: Bool {
        Bundle.main.url(forResource: assetName, withExtension: "json") != nil
            || Bundle.main.url(forResource: assetName, withExtension: "lottie") != nil
    }
}
