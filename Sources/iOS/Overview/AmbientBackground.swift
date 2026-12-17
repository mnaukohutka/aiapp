import SwiftUI

/// Jemné pozadí, které se během dne mění: ráno chladné, dopoledne svěží,
/// odpoledne teplé a večer klidné. Drží se zpátky, aby nepřebilo obsah.
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme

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

    var body: some View {
        ZStack {
            Color.osaBackground
            LinearGradient(
                colors: [tint.opacity(colorScheme == .dark ? 0.24 : 0.14), .clear],
                startPoint: .top,
                endPoint: UnitPoint(x: 0.5, y: 0.55)
            )
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 1.2), value: tint)
    }
}
