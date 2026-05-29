import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Reminder.dueDate, order: .forward) private var reminders: [Reminder]
    @AppStorage("settings.theme") private var themeRaw: String = ThemePalette.default.rawValue
    @AppStorage("settings.sound") private var soundRaw: String = SoundIdentifier.ding.rawValue
    @AppStorage("settings.haptic") private var hapticEnabled: Bool = true
    @State private var showingCompose = false
    @State private var confettiTrigger: Int = 0
    @State private var toastVisible: Bool = false
    @State private var showingPaywall = false

    private var theme: ThemePalette {
        ThemePalette(rawValue: themeRaw) ?? .default
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ColorTokens.scaffold.ignoresSafeArea()
                VStack(spacing: 0) {
                    header
                    content
                }
                fab
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingCompose) {
                ComposeSheet()
                    .presentationDetents([.medium, .large])
            }
            .overlay { PetalConfetti(trigger: confettiTrigger, theme: theme) }
            .overlay(alignment: .bottom) {
                CompletionToast(visible: toastVisible, theme: theme)
                    .padding(.bottom, 100)
            }
            .overlay(alignment: .top) {
                if !Entitlements.shared.isLifetimeUnlocked {
                    TrialBanner(
                        daysLeft: TrialState.default.remainingDays(now: Date()),
                        theme: theme,
                        onTap: { showingPaywall = true }
                    )
                    .padding(.top, 110)
                }
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView()
            }
        }
    }

    /// 直接从 @Query 派生的分组,数据变更时随 body 同步重算,无异步竞态。
    private var grouped: [HomeSection: [Reminder]] {
        HomeViewModel.group(
            reminders,
            now: Date(),
            calculator: NextOccurrenceCalculator(converter: LunarConverter())
        )
    }

    @ViewBuilder
    private var content: some View {
        let grouped = self.grouped
        if grouped.values.contains(where: { !$0.isEmpty }) {
            listBody(grouped: grouped)
        } else {
            Spacer()
            EmptyStateView(theme: theme)
            Spacer()
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(dateString)
                    .font(.system(size: 13))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .tracking(0.5)
                Text("brand_name")
                    .font(.system(size: 32, weight: .bold))
            }
            Spacer()
            NavigationLink { SettingsView() } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 22))
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private func listBody(grouped: [HomeSection: [Reminder]]) -> some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(HomeSection.allCases) { section in
                    if let items = grouped[section], !items.isEmpty {
                        sectionLabel(section)
                        ForEach(items) { r in
                            if r.type == .anniversary {
                                let next = NextOccurrenceCalculator(converter: LunarConverter())
                                    .next(after: Date(), dueDate: r.dueDate, type: .anniversary, calendarKind: r.calendarKind) ?? r.dueDate
                                AnniversaryRow(
                                    reminder: r,
                                    nextOccurrence: next,
                                    daysUntil: DaysUntil.days(from: Date(), to: next),
                                    theme: theme
                                )
                            } else {
                                ReminderRow(
                                    reminder: r,
                                    onComplete: { complete(r) },
                                    theme: theme
                                )
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 96)
        }
    }

    private func sectionLabel(_ section: HomeSection) -> some View {
        Text(section.titleKey)
            .font(.system(size: 12, weight: .semibold))
            .tracking(1.2)
            .foregroundStyle(ColorTokens.textDisabled)
            .padding(.horizontal, 28)
            .padding(.top, 18)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var fab: some View {
        Button(action: { showingCompose = true }) {
            Image(systemName: "plus")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(
                    LinearGradient(
                        colors: [theme.primary, theme.primaryDeep],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(Circle())
                .shadow(color: theme.primaryDeep.opacity(0.4), radius: 12, x: 0, y: 8)
        }
        .padding(.trailing, 24)
        .padding(.bottom, 32)
    }

    private func complete(_ r: Reminder) {
        let reminderId = r.id
        if hapticEnabled { Haptic.fire(.medium) }
        let sound = SoundIdentifier(rawValue: soundRaw) ?? .ding
        SoundPlayer.shared.play(sound)
        confettiTrigger &+= 1
        toastVisible = true
        try? ReminderRepository(context: context).delete(r)
        // grouped 是 @Query 的派生计算值,删除后 body 自动重算,无需手动 reload
        Task {
            let scheduler = NotificationScheduler(calculator: NextOccurrenceCalculator(converter: LunarConverter()))
            await scheduler.cancel(reminderId: reminderId)
        }
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            await MainActor.run { toastVisible = false }
        }
    }

    private var dateString: String {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMMdEEEE")
        f.locale = Locale.current
        return f.string(from: Date())
    }
}
