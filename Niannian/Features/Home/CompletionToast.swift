import SwiftUI

struct CompletionToast: View {
    let visible: Bool
    let theme: ThemePalette

    var body: some View {
        Text(loc("done_toast"))
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(theme.primaryDeep)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(ColorTokens.card)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: ColorTokens.textPrimary.opacity(0.08), radius: 12, y: 4)
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : 30)
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: visible)
    }
}
