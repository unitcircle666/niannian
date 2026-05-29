import SwiftUI

struct SoundPickerView: View {
    @Binding var selected: String
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.default.rawValue
    @State private var showingPaywall = false

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(SoundIdentifier.allCases, id: \.self) { s in
                    Button {
                        if isLocked(s) {
                            showingPaywall = true
                        } else {
                            selected = s.rawValue
                            SoundPlayer.shared.play(s)
                        }
                    } label: {
                        HStack {
                            Text(s.displayName)
                                .foregroundStyle(ColorTokens.textPrimary)
                            if isLocked(s) {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(ColorTokens.textDisabled)
                            }
                            Spacer()
                            if selected == s.rawValue {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(theme.primaryDeep)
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
        .navigationTitle(Text("sound_picker_title"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPaywall) { PaywallView() }
    }

    private func isLocked(_ s: SoundIdentifier) -> Bool {
        if Entitlements.shared.hasAccess { return false }  // unlocked OR trial active
        return !(s == .ding || s == .silent)
    }
}
