import SwiftUI

/// Jemné pozadí, které se během dne mění: ráno chladné, dopoledne svěží,
/// odpoledne teplé a večer klidné. Barvy zůstávají, jen se pomalu přelévají.
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var tint: Color {
        let hour = DayMath.calendar.component(.hour, from: .now)
        switch hour {
        case 5..<9: return .blue
        case 9..<15: return .teal
        case 15..<19: return .orange
        case 19..<22: return .indigo
        default: return .purple
        }
    }

    private var strength: Double {
        colorScheme == .dark ? 0.26 : 0.16
    }

    var body: some View {
        ZStack {
            Color.osaBackground
            waves
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 1.2), value: tint)
    }

    private struct Blob {
        let phase: Double
        let speed: Double
        let xAmplitude: Double
        let baseY: Double
        let yAmplitude: Double
        let baseRadius: Double
        let radiusAmplitude: Double
        let aspect: Double
        let opacity: Double
    }

    private static let blobs: [Blob] = [
        Blob(phase: 0.0, speed: 0.075, xAmplitude: 0.22, baseY: 0.03,
             yAmplitude: 0.025, baseRadius: 0.36, radiusAmplitude: 0.10,
             aspect: 1.25, opacity: 1.0),
        Blob(phase: 2.1, speed: 0.054, xAmplitude: 0.26, baseY: 0.05,
             yAmplitude: 0.020, baseRadius: 0.30, radiusAmplitude: 0.12,
             aspect: 0.85, opacity: 0.7),
        Blob(phase: 4.2, speed: 0.093, xAmplitude: 0.18, baseY: 0.02,
             yAmplitude: 0.030, baseRadius: 0.40, radiusAmplitude: 0.08,
             aspect: 1.0, opacity: 0.5)
    ]

    private var waves: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0, paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                for blob in Self.blobs {
                    let sway = sin(time * blob.speed + blob.phase) * 0.7
                        + sin(time * blob.speed * 1.7 + blob.phase * 0.6) * 0.3
                    let breathe = cos(time * blob.speed * 0.8 + blob.phase)

                    let center = CGPoint(
                        x: size.width * (0.5 + blob.xAmplitude * sway),
                        y: size.height * (blob.baseY + blob.yAmplitude * (0.5 + 0.5 * breathe))
                    )
                    let radius = size.height * (blob.baseRadius + blob.radiusAmplitude * breathe)
                    let width = radius * 2 * blob.aspect
                    let rect = CGRect(
                        x: center.x - width / 2,
                        y: center.y - radius,
                        width: width,
                        height: radius * 2
                    )
                    let opacity = strength * blob.opacity

                    canvas.fill(
                        Path(ellipseIn: rect),
                        with: .radialGradient(
                            Gradient(colors: [tint.opacity(opacity), tint.opacity(0)]),
                            center: center,
                            startRadius: 0,
                            endRadius: radius
                        )
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }
}
