import SwiftUI

/// 闪电胶囊详情：展示完整文本与记录时间，可编辑 / 删除。
struct ThoughtDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage(AppSettings.skipDeleteConfirmKey) private var skipDeleteConfirm: Bool = false

    let thought: Thought

    @State private var editing = false
    @State private var pendingDelete = false
    @State private var dontAskAgain = false

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ZStack {
            ColorTokens.scaffold.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(theme.primaryDeep)
                        Text(ThoughtDateFormat.detail(thought.createdAt))
                            .font(.system(size: 13))
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                    Text(thought.text)
                        .font(.system(size: 18))
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineSpacing(5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .padding(20)
                .background(ColorTokens.card)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }
            deleteOverlay
        }
        .navigationTitle(Text(loc("thought_detail_title")))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { editing = true } label: { Image(systemName: "pencil") }
                Button { requestDelete() } label: {
                    Image(systemName: "trash").foregroundStyle(ColorTokens.danger)
                }
            }
        }
        .tint(theme.primaryDeep)
        .sheet(isPresented: $editing) {
            ThoughtComposeSheet(editing: thought).presentationDetents([.medium])
        }
    }

    @ViewBuilder private var deleteOverlay: some View {
        if pendingDelete {
            ConfirmDialog(iconName: "trash", title: loc("confirm_delete_title"), message: loc("confirm_delete_msg"),
                          confirmText: loc("confirm_delete"), isDestructive: true, theme: theme, dontAskAgain: $dontAskAgain,
                          onCancel: { pendingDelete = false },
                          onConfirm: { if dontAskAgain { skipDeleteConfirm = true }; commitDelete() })
        }
    }

    private func requestDelete() {
        if skipDeleteConfirm { commitDelete() } else { dontAskAgain = false; pendingDelete = true }
    }

    private func commitDelete() {
        pendingDelete = false
        Haptic.fire(.soft); SoundPlayer.shared.play(.delete)
        try? ThoughtRepository(context: context).delete(thought)
        dismiss()
    }
}
