import SwiftUI

/// Jedno místo, odkud se spouští konfety. Kdokoli je může vyvolat.
@Observable
final class ConfettiCenter {
    static let shared = ConfettiCenter()
    private(set) var burstID = 0

    func burst() {
        burstID += 1
    }
}

/// Krátký výbuch konfet přes celou obrazovku. Nedotýká se obsahu.
struct ConfettiOverlay: View {
    let burstID: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isRunning = false
    @State private var start = Date.distantPast
    @State private var particles: [ConfettiParticle] = []

    private let duration: TimeInterval = 1.6

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isRunning)) { context in
            Canvas { canvas, size in
                let elapsed = context.date.timeIntervalSince(start)
                guard elapsed >= 0, elapsed <= duration else { return }
                for particle in particles {
                    particle.draw(in: canvas, size: size, elapsed: elapsed, duration: duration)
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
        .onChange(of: burstID) { _, _ in run() }
    }

    private func run() {
        guard !reduceMotion else { return }
        particles = ConfettiParticle.burst()
        start = .now
        isRunning = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(duration))
            isRunning = false
        }
    }
}

struct ConfettiParticle: Identifiable {
    let id = UUID()
    let originX: CGFloat
    let velocityX: CGFloat
    let velocityY: CGFloat
    let size: CGFloat
    let spin: Double
    let color: Color
    let delay: Double

    private static let palette: [Color] = [
        .osaToday, .osaExam, .osaHomework, .pink, .orange, .teal, .indigo, .yellow
    ]

    static func burst() -> [ConfettiParticle] {
        (0..<54).map { _ in
            ConfettiParticle(
                originX: CGFloat.random(in: 0.15...0.85),
                velocityX: CGFloat.random(in: -190...190),
                velocityY: CGFloat.random(in: 620...980),
                size: CGFloat.random(in: 5...9),
                spin: Double.random(in: -8...8),
                color: palette.randomElement() ?? .osaToday,
                delay: Double.random(in: 0...0.08)
            )
        }
    }

    func draw(in canvas: GraphicsContext, size: CGSize, elapsed: TimeInterval, duration: TimeInterval) {
        let time = elapsed - delay
        guard time > 0 else { return }

        let gravity: CGFloat = 1500
        let x = originX * size.width + velocityX * CGFloat(time)
        let y = size.height * 0.62 - velocityY * CGFloat(time) + 0.5 * gravity * CGFloat(time * time)
        guard y < size.height + 40 else { return }

        let fade = max(0, 1 - time / duration)
        var layer = canvas
        layer.opacity = fade
        layer.translateBy(x: x, y: y)
        layer.rotate(by: .radians(spin * time))

        let rect = CGRect(x: -size.width / 2, y: -size.height / 2, width: self.size, height: self.size * 0.6)
        layer.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(color))
    }
}
