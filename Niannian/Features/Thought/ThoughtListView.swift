import SwiftUI
import SwiftData

/// 闪电胶囊列表二级页：倒序展示最近记录的想法。点开看完整内容，左滑删除，右下角悬浮新增。
struct ThoughtListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Thought.createdAt, order: .reverse) private var thoughts: [Thought]
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage(AppSettings.skipDeleteConfirmKey) private var skipDeleteConfirm: Bool = false

    @State private var showingCompose = false
    @State private var pendingDelete: Thought?
    @State private var dontAskAgain = false

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ZStack {
            ColorTokens.scaffold.ignoresSafeArea()
            if thoughts.isEmpty { emptyState } else { list }
            deleteOverlay
        }
        .overlay(alignment: .bottomTrailing) {
            FloatingAddButton(theme: theme) { showingCompose = true }
        }
        .navigationTitle(Text(loc("thought_title")))
        .navigationBarTitleDisplayMode(.large)
        .tint(theme.primaryDeep)
        .sheet(isPresented: $showingCompose) {
            ThoughtComposeSheet().presentationDetents([.medium])
        }
    }

    private var list: some View {
        List {
            ForEach(thoughts) { t in
                NavigationLink { ThoughtDetailView(thought: t) } label: {
                    ThoughtRow(thought: t, theme: theme)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) { requestDelete(t) } label: {
                        Label(loc("confirm_delete"), systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "bolt").font(.system(size: 52, weight: .light)).foregroundStyle(theme.primaryDeep)
            Text(loc("thought_list_empty")).font(.system(size: 15)).foregroundStyle(ColorTokens.textSecondary)
        }
    }

    @ViewBuilder private var deleteOverlay: some View {
        if let t = pendingDelete {
            ConfirmDialog(iconName: "trash", title: loc("confirm_delete_title"), message: loc("confirm_delete_msg"),
                          confirmText: loc("confirm_delete"), isDestructive: true, theme: theme, dontAskAgain: $dontAskAgain,
                          onCancel: { pendingDelete = nil },
                          onConfirm: { if dontAskAgain { skipDeleteConfirm = true }; commitDelete(t) })
        }
    }

    private func requestDelete(_ t: Thought) {
        if skipDeleteConfirm { commitDelete(t) } else { dontAskAgain = false; pendingDelete = t }
    }

    private func commitDelete(_ t: Thought) {
        pendingDelete = nil
        Haptic.fire(.soft); SoundPlayer.shared.play(.delete)
        try? ThoughtRepository(context: context).delete(t)
    }
}
