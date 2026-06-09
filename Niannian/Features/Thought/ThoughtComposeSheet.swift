import SwiftUI

/// 闪电胶囊新建 / 编辑底部 sheet。editing 非 nil 为编辑态（预填文本）。
struct ThoughtComposeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @AppStorage(AppSettings.themeKey) private var themeRaw: String = ThemePalette.default.rawValue
    @FocusState private var focused: Bool

    @State private var text: String
    @State private var hasError = false

    let editing: Thought?

    init(editing: Thought? = nil) {
        self.editing = editing
        _text = State(initialValue: editing?.text ?? "")
    }

    private var theme: ThemePalette { ThemePalette(rawValue: themeRaw) ?? .default }

    var body: some View {
        ZStack {
            ColorTokens.scaffold.ignoresSafeArea()
            VStack(spacing: 0) {
                grabber
                Text(loc(editing == nil ? "thought_compose_title" : "thought_compose_title_edit"))
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(ColorTokens.textPrimary)
                    .padding(.bottom, 16)

                editor
                Spacer(minLength: 0)
                cta
            }
        }
        .presentationDragIndicator(.hidden)
        .onAppear { focused = true }
    }

    private var grabber: some View {
        Capsule()
            .fill(ColorTokens.divider)
            .frame(width: 40, height: 5)
            .padding(.top, 10)
            .padding(.bottom, 14)
    }

    /// 多行文本输入：列表里截断为单行，这里允许写完整想法。
    private var editor: some View {
        TextField(loc("thought_compose_placeholder"), text: Binding(
            get: { text },
            set: { v in
                text = v
                if hasError && !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { hasError = false }
            }
        ), axis: .vertical)
        .font(.system(size: 17))
        .lineLimit(3...10)
        .focused($focused)
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(ColorTokens.card)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(hasError ? Color.red.opacity(0.6) : .clear, lineWidth: 1.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 24)
    }

    private var cta: some View {
        Button(action: save) {
            HStack(spacing: 6) {
                Image(systemName: "bolt.fill").font(.system(size: 14))
                Text(loc(editing == nil ? "compose_cta" : "compose_cta_edit"))
            }
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(colors: [theme.primary, theme.primaryDeep],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(Capsule())
            .shadow(color: theme.primaryDeep.opacity(0.3), radius: 12, y: 6)
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 24)
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { hasError = true; return }
        let repo = ThoughtRepository(context: context)
        do {
            if let editing {
                try repo.update(editing, text: trimmed)
            } else {
                try repo.create(text: trimmed)
            }
            Haptic.fire(.light)
            SoundPlayer.shared.play(.create)
            dismiss()
        } catch {
            hasError = true
        }
    }
}
