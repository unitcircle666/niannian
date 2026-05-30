import SwiftUI

/// 可复用二次确认弹窗：居中卡片 + 可选"以后不再提示"勾选。
/// 用于完成 / 删除——SwiftUI 原生 alert 不支持勾选框，故自定义。
/// 不违反「完成即销毁」：确认后仍硬删除，只多一步可永久关闭的提示。
struct ConfirmDialog: View {
    let iconName: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let confirmText: LocalizedStringKey
    let isDestructive: Bool
    let theme: ThemePalette
    @Binding var dontAskAgain: Bool
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
                .onTapGesture(perform: onCancel)
            VStack(spacing: 0) {
                Image(systemName: iconName)
                    .font(.system(size: 30))
                    .foregroundStyle(isDestructive ? ColorTokens.danger : ColorTokens.success)
                    .padding(.bottom, 12)
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                    .padding(.bottom, 8)
                Text(message)
                    .font(.system(size: 13))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .padding(.bottom, 16)
                dontAskRow
                    .padding(.bottom, 18)
                buttons
            }
            .padding(EdgeInsets(top: 26, leading: 22, bottom: 16, trailing: 22))
            .frame(maxWidth: 300)
            .background(ColorTokens.card)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.28), radius: 30, y: 12)
            .padding(.horizontal, 30)
        }
        .transition(.opacity)
    }

    /// "以后不再提示"勾选行。勾选后由调用方写入对应 @AppStorage。
    private var dontAskRow: some View {
        Button(action: { dontAskAgain.toggle() }) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(ColorTokens.textDisabled, lineWidth: 1.5)
                        .frame(width: 20, height: 20)
                    if dontAskAgain {
                        RoundedRectangle(cornerRadius: 6).fill(ColorTokens.success).frame(width: 20, height: 20)
                        Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                    }
                }
                Text("confirm_dont_ask")
                    .font(.system(size: 13))
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .buttonStyle(.plain)
    }

    /// 取消 / 确认两个操作按钮行。
    private var buttons: some View {
        HStack(spacing: 10) {
            Button(action: onCancel) {
                Text("confirm_cancel")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ColorTokens.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(ColorTokens.canvas)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            Button(action: onConfirm) {
                Text(confirmText)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(confirmBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    /// 确认按钮背景：破坏性操作用 danger 纯色，非破坏性用主题渐变。
    @ViewBuilder private var confirmBackground: some View {
        if isDestructive {
            ColorTokens.danger
        } else {
            LinearGradient(colors: [theme.primary, theme.primaryDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}
