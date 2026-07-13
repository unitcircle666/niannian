import SwiftUI

struct SettingsView: View {
    @AppStorage("settings.haptic") private var hapticEnabled: Bool = true
    @AppStorage("settings.crashReporting") private var crashReportingEnabled: Bool = true
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @State private var localization = LocalizationManager.shared

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ScrollView {
            VStack(spacing: 4) {
                section(loc("settings_section_haptic")) {
                    toggleRow(icon: "iphone.radiowaves.left.and.right",
                              title: loc("settings_haptic"), isOn: $hapticEnabled)
                }
                section(loc("settings_section_anniv")) {
                    NavigationLink { AnnivAdvanceView() } label: {
                        row(icon: "calendar", title: loc("settings_anniv_advance"), value: advanceValueText)
                    }
                }
                section(loc("settings_section_appearance")) {
                    NavigationLink { ThemePickerView(selected: $themeRaw) } label: {
                        row(icon: "paintpalette",
                            title: loc("settings_theme"),
                            value: ThemePalette(rawValue: themeRaw)?.displayName)
                    }
                    NavigationLink { LanguagePickerView() } label: {
                        row(icon: "globe",
                            title: loc("settings_language"),
                            value: localization.language.displayName)
                    }
                }
                section(loc("settings_section_backup")) {
                    NavigationLink { ExportImportView() } label: {
                        row(icon: "square.and.arrow.up", title: loc("settings_export_import"), value: nil)
                    }
                }
                section(loc("settings_section_diagnostics")) {
                    toggleRow(icon: "ladybug",
                              title: loc("settings_crash_reporting"),
                              isOn: $crashReportingEnabled)
                    Text(loc("settings_crash_reporting_footer"))
                        .font(.system(size: 12))
                        .foregroundStyle(ColorTokens.textDisabled)
                        .padding(.horizontal, 28)
                        .padding(.top, 6)
                    // TEMP: Sentry 上报验证用，验证完务必删除本 Button
                    Button {
                        fatalError("Sentry test crash")
                    } label: {
                        Text(verbatim: "（临时）触发测试崩溃")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 28)
                            .padding(.top, 12)
                    }
                }
                section(loc("settings_section_brand")) {
                    NavigationLink { PaywallView() } label: {
                        row(icon: "lock.open",
                            title: loc("settings_unlock_title"),
                            value: Entitlements.shared.isLifetimeUnlocked
                                ? loc("settings_unlocked")
                                : loc("settings_unlock_price"))
                    }
                    NavigationLink { AboutView() } label: {
                        row(icon: "info.circle", title: loc("settings_about"), value: nil)
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .background(ColorTokens.scaffold)
        .navigationTitle(Text(loc("settings_title")))
        .navigationBarTitleDisplayMode(.large)
    }

    /// 设置行右侧显示当前提前提醒档位。
    private var advanceValueText: String {
        advanceDays == 0
            ? loc("anniv_advance_sameday")
            : String(format: loc("anniv_advance_days_fmt"), advanceDays)
    }

    private func section<Content: View>(_ titleKey: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titleKey)
                .font(.system(size: 12, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(ColorTokens.textDisabled)
                .padding(.horizontal, 28)
                .padding(.top, 18)
                .padding(.bottom, 4)
            content()
        }
    }

    private func row(icon: String, title: String, value: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(theme.primaryDeep)
                .frame(width: 32, height: 32)
                .background(theme.primary.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(ColorTokens.textPrimary)
            Spacer()
            if let value = value {
                Text(value)
                    .font(.system(size: 14))
                    .foregroundStyle(ColorTokens.textDisabled)
            }
            Image(systemName: "chevron.right")
                .foregroundStyle(ColorTokens.textDisabled)
                .font(.system(size: 14, weight: .medium))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16)
    }

    private func toggleRow(icon: String, title: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(theme.primaryDeep)
                .frame(width: 32, height: 32)
                .background(theme.primary.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(ColorTokens.textPrimary)
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(theme.primary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16)
    }
}
