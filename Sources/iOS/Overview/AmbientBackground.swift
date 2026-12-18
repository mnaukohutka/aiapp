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

    private var waves: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0, paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                for index in 0..<3 {
                    let phase = Double(index) * 2.1
                    let sway = sin(time * 0.11 + phase)
                    let breathe = cos(time * 0.08 + phase)

                    let center = CGPoint(
                        x: size.width * (0.5 + 0.22 * sway),
                        y: size.height * (0.02 + 0.05 * (1 + breathe) / 2)
                    )
                    let radius = size.height * (0.34 + 0.1 * breathe)
                    let opacity = strength * (index == 0 ? 1 : 0.55)

                    canvas.fill(
                        Path(ellipseIn: CGRect(
                            x: center.x - radius,
                            y: center.y - radius,
                            width: radius * 2,
                            height: radius * 2
                        )),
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
