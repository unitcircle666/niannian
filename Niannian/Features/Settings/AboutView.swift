import SwiftUI

struct AboutView: View {
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Spacer().frame(height: 32)
                Text("brand_name")
                    .font(.system(size: 36, weight: .bold))
                Text(verbatim: "v\(appVersion)")
                    .font(.system(size: 14))
                    .foregroundStyle(ColorTokens.textDisabled)
                Text("about_tagline")
                    .font(.system(size: 16))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .padding(.horizontal, 32)
                    .multilineTextAlignment(.center)
                Spacer().frame(height: 32)
                Text("about_footer")
                    .font(.system(size: 12))
                    .foregroundStyle(ColorTokens.textDisabled)
                Spacer()
            }
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.scaffold)
        .navigationTitle(Text("about_nav_title"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
