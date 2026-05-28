import SwiftUI

struct PetalConfetti: View {
    var trigger: Int

    @State private var petals: [Petal] = []
    @State private var canvasSize: CGSize = .zero

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ForEach(petals) { p in
                    Text(p.emoji)
                        .font(.system(size: p.size))
                        .position(x: p.x, y: p.y)
                        .opacity(p.opacity)
                        .rotationEffect(.degrees(p.rotation))
                }
            }
            .onAppear { canvasSize = proxy.size }
            .onChange(of: proxy.size) { _, newSize in canvasSize = newSize }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, _ in launch() }
    }

    private func launch() {
        guard canvasSize.width > 0, canvasSize.height > 0 else { return }
        let centerX = canvasSize.width / 2
        let centerY = canvasSize.height / 2
        petals = (0..<5).map { _ in
            Petal(
                emoji: ["🌸", "✨", "🌷", "💕", "🍃"].randomElement()!,
                size: CGFloat.random(in: 14...22),
                x: centerX + CGFloat.random(in: -80...80),
                y: centerY,
                opacity: 1,
                rotation: 0
            )
        }
        withAnimation(.spring(response: 1.5, dampingFraction: 0.7)) {
            for i in petals.indices {
                petals[i].y -= CGFloat.random(in: 100...200)
                petals[i].opacity = 0
                petals[i].rotation = Double.random(in: -45...45)
            }
        }
    }
}

private struct Petal: Identifiable {
    let id = UUID()
    let emoji: String
    let size: CGFloat
    var x: CGFloat
    var y: CGFloat
    var opacity: Double
    var rotation: Double
}
