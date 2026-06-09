import SwiftUI

/// 闪电胶囊列表单行：时间 + 单行文本（截断）。
struct ThoughtRow: View {
    let thought: Thought
    let theme: ThemePalette

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "bolt.fill")
                .font(.system(size: 15))
                .foregroundStyle(theme.primaryDeep)
                .frame(width: 32, height: 32)
                .background(theme.primary.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(thought.text)
                    .font(.system(size: 15))
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(ThoughtDateFormat.list(thought.createdAt))
                    .font(.system(size: 12))
                    .foregroundStyle(ColorTokens.textDisabled)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .foregroundStyle(ColorTokens.textDisabled)
                .font(.system(size: 14, weight: .medium))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

/// 闪电胶囊时间文案：跟随当前界面语言的 locale。
@MainActor
enum ThoughtDateFormat {
    /// 列表行用紧凑日期 + 时间。
    static func list(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = LocalizationManager.shared.locale
        f.setLocalizedDateFormatFromTemplate("MMMdHmm")
        return f.string(from: date)
    }

    /// 详情页用完整日期 + 星期 + 时间。
    static func detail(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = LocalizationManager.shared.locale
        f.setLocalizedDateFormatFromTemplate("yMMMdEEEEHmm")
        return f.string(from: date)
    }
}
