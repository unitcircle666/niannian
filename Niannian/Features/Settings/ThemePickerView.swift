import SwiftUI

struct ThemePickerView: View {
    @Binding var selected: String
    @State private var showingPaywall = false

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(ThemePalette.allCases, id: \.self) { t in
                    Button {
                        if isLocked(t) {
                            showingPaywall = true
                        } else {
                            selected = t.rawValue
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Circle().fill(t.primary).frame(width: 32, height: 32)
                            Text(t.displayName)
                                .foregroundStyle(ColorTokens.textPrimary)
                            if isLocked(t) {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(ColorTokens.textDisabled)
                            }
                            Spacer()
                            if selected == t.rawValue {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(t.primaryDeep)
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
        .navigationTitle(Text(loc("theme_picker_title")))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showingPaywall) { PaywallView() }
    }

    private func isLocked(_ t: ThemePalette) -> Bool {
        if Entitlements.shared.hasAccess { return false }
        return t != .pink && t != .slate && t != .blue
    }
}
