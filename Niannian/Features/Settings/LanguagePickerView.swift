import SwiftUI

/// 应用内语言选择页。点选即写入 `LocalizationManager`，免重启切换界面语言。
/// 样式对齐 `ThemePickerView`，保持设置项观感一致。
struct LanguagePickerView: View {
    @State private var localization = LocalizationManager.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(AppLanguage.allCases) { lang in
                    Button {
                        localization.language = lang
                    } label: {
                        HStack(spacing: 14) {
                            Text(lang.displayName)
                                .font(.system(size: 15))
                                .foregroundStyle(ColorTokens.textPrimary)
                            Spacer()
                            if localization.language == lang {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(ColorTokens.textSecondary)
                                    .font(.system(size: 14, weight: .semibold))
                            }
                        }
                        .padding(18)
                        .background(ColorTokens.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal, 16)
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .background(ColorTokens.scaffold)
        .navigationTitle(Text(loc("settings_language")))
        .navigationBarTitleDisplayMode(.inline)
    }
}
