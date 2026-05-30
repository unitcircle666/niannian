import SwiftUI
import UIKit

struct SettingsView: View {
    @AppStorage("settings.haptic") private var hapticEnabled: Bool = true
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage("settings.showLunar") private var showLunar: Bool = true
    @AppStorage(AppSettings.annivAdvanceDaysKey) private var advanceDays: Int = AppSettings.defaultAdvanceDays
    @Environment(\.openURL) private var openURL

    private var shouldShowLunarSection: Bool {
        let langs = Locale.preferredLanguages
        return langs.contains { $0.starts(with: "zh") }
    }

    private var currentLanguageDisplayName: String {
        guard let code = Locale.preferredLanguages.first else { return "" }
        let loc = Locale(identifier: code)
        return loc.localizedString(forIdentifier: code) ?? code
    }

    private func openLanguageSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 4) {
                section("settings_section_haptic") {
                    toggleRow(icon: "iphone.radiowaves.left.and.right",
                              title: String(localized: "settings_haptic"), isOn: $hapticEnabled)
                }
                section("settings_section_anniv") {
                    NavigationLink { AnnivAdvanceView() } label: {
                        row(icon: "calendar", title: String(localized: "settings_anniv_advance"), value: advanceValueText)
                    }
                }
                section("settings_section_appearance") {
                    NavigationLink { ThemePickerView(selected: $themeRaw) } label: {
                        row(icon: "paintpalette",
                            title: String(localized: "settings_theme"),
                            value: ThemePalette(rawValue: themeRaw)?.displayName)
                    }
                    Button(action: openLanguageSettings) {
                        row(icon: "globe",
                            title: String(localized: "settings_language"),
                            value: currentLanguageDisplayName)
                    }
                    .buttonStyle(.plain)
                }
                if shouldShowLunarSection {
                    section("settings_section_lunar") {
                        toggleRow(icon: "moon.stars", title: String(localized: "settings_show_lunar"), isOn: $showLunar)
                    }
                }
                section("settings_section_backup") {
                    NavigationLink { ExportImportView() } label: {
                        row(icon: "square.and.arrow.up", title: String(localized: "settings_export_import"), value: nil)
                    }
                }
                section("settings_section_brand") {
                    NavigationLink { PaywallView() } label: {
                        row(icon: "lock.open",
                            title: String(localized: "settings_unlock_title"),
                            value: Entitlements.shared.isLifetimeUnlocked
                                ? String(localized: "settings_unlocked")
                                : String(localized: "settings_unlock_price"))
                    }
                    NavigationLink { AboutView() } label: {
                        row(icon: "info.circle", title: String(localized: "settings_about"), value: nil)
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .background(ColorTokens.scaffold)
        .navigationTitle(Text("settings_title"))
        .navigationBarTitleDisplayMode(.large)
    }

    /// 设置行右侧显示当前提前提醒档位。
    private var advanceValueText: String {
        advanceDays == 0
            ? String(localized: "anniv_advance_sameday")
            : String(format: String(localized: "anniv_advance_days_fmt"), advanceDays)
    }

    private func section<Content: View>(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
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
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(width: 32, height: 32)
                .background(ColorTokens.canvas)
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
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(width: 32, height: 32)
                .background(ColorTokens.canvas)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(ColorTokens.textPrimary)
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(ColorTokens.success)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(ColorTokens.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16)
    }
}
