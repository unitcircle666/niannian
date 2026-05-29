import SwiftUI

// MARK: - Philosophy hero: 旋转飘落的花瓣

struct PhilosophyHero: View {
    let theme: ThemePalette
    @State private var pulse = false

    var body: some View {
        ZStack {
            ForEach(0..<6) { i in
                Petal(theme: theme, delay: Double(i) * 0.2)
            }
            Image(systemName: "heart.fill")
                .font(.system(size: 64, weight: .light))
                .foregroundStyle(
                    LinearGradient(
                        colors: [theme.primary, theme.primaryDeep],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .scaleEffect(pulse ? 1.08 : 1.0)
                .shadow(color: theme.primaryDeep.opacity(0.35), radius: 24, y: 8)
        }
        .frame(width: 240, height: 240)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

private struct Petal: View {
    let theme: ThemePalette
    let delay: Double
    @State private var angle: Double = 0
    @State private var radius: CGFloat = 30
    @State private var opacity: Double = 0

    var body: some View {
        Image(systemName: "leaf.fill")
            .font(.system(size: 16))
            .foregroundStyle(theme.primary.opacity(0.55))
            .rotationEffect(.degrees(angle))
            .offset(x: cos(angle * .pi / 180) * radius, y: sin(angle * .pi / 180) * radius)
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeOut(duration: 0.4).delay(delay)) {
                    opacity = 1
                }
                withAnimation(.linear(duration: 6).delay(delay).repeatForever(autoreverses: false)) {
                    angle = 360
                }
                withAnimation(.easeInOut(duration: 3.0).delay(delay).repeatForever(autoreverses: true)) {
                    radius = 90
                }
            }
    }
}

// MARK: - Features hero: 日历 + 农历章 + 提醒铃铛切换

struct FeaturesHero: View {
    let theme: ThemePalette
    @State private var step: Int = 0

    private let icons: [String] = ["calendar", "bell.fill", "moon.stars.fill"]

    var body: some View {
        ZStack {
            Circle()
                .fill(theme.primary.opacity(0.15))
                .frame(width: 220, height: 220)
            Circle()
                .fill(theme.primary.opacity(0.3))
                .frame(width: 150, height: 150)
            ForEach(0..<icons.count, id: \.self) { i in
                Image(systemName: icons[i])
                    .font(.system(size: 56, weight: .light))
                    .foregroundStyle(theme.primaryDeep)
                    .opacity(step == i ? 1 : 0)
                    .scaleEffect(step == i ? 1 : 0.6)
            }
        }
        .frame(width: 240, height: 240)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) {
                    step = (step + 1) % icons.count
                }
            }
        }
    }
}

// MARK: - Start hero: 勾选 → 花瓣飞起 → 圆收拢

struct StartHero: View {
    let theme: ThemePalette
    @State private var phase: Int = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(ColorTokens.textDisabled.opacity(0.3), lineWidth: 2)
                .frame(width: 120, height: 120)
                .scaleEffect(phase == 0 ? 1 : 0.6)
                .opacity(phase == 2 ? 0 : 1)

            Circle()
                .fill(ColorTokens.success)
                .frame(width: 120, height: 120)
                .scaleEffect(phase >= 1 ? 1 : 0.001)
                .opacity(phase == 2 ? 0 : 1)

            Image(systemName: "checkmark")
                .font(.system(size: 56, weight: .bold))
                .foregroundStyle(.white)
                .opacity(phase >= 1 ? 1 : 0)
                .scaleEffect(phase >= 1 ? 1 : 0.4)
                .opacity(phase == 2 ? 0 : 1)

            ForEach(0..<6) { i in
                Image(systemName: "leaf.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(theme.primary)
                    .offset(
                        x: phase == 2 ? cos(Double(i) * .pi / 3) * 130 : 0,
                        y: phase == 2 ? sin(Double(i) * .pi / 3) * 130 : 0
                    )
                    .opacity(phase == 2 ? 0 : (phase == 1 ? 1 : 0))
                    .rotationEffect(.degrees(Double(i) * 60))
            }
        }
        .frame(width: 240, height: 240)
        .task {
            while !Task.isCancelled {
                phase = 0
                try? await Task.sleep(nanoseconds: 700_000_000)
                withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) { phase = 1 }
                try? await Task.sleep(nanoseconds: 900_000_000)
                withAnimation(.easeOut(duration: 0.8)) { phase = 2 }
                try? await Task.sleep(nanoseconds: 1_200_000_000)
            }
        }
    }
}
