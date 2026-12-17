import SwiftUI

extension Color {
    init(palette: PaletteColor) {
        self.init(red: palette.red, green: palette.green, blue: palette.blue)
    }

    static func osa(_ name: String) -> Color {
        Color(palette: Palette.color(for: name))
    }

    static let osaToday = Color(red: 0.20, green: 0.62, blue: 0.36)
    static let osaExam = Color(red: 0.85, green: 0.24, blue: 0.26)
    static let osaHomework = Color(red: 0.93, green: 0.53, blue: 0.15)
}

/// Barevná tečka nebo štítek používaný napříč aplikací.
struct SubjectBadge: View {
    let iconName: String
    let color: Color
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: iconName)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color, in: .rect(cornerRadius: size * 0.32, style: .continuous))
    }
}

struct StatusIcon: View {
    let systemName: String
    let tint: Color
    var label: String?

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(tint)
            .accessibilityLabel(label ?? "")
    }
}

extension Binding where Value == Int {
    /// Binding pro picker s číslem hodiny.
    static func minutes(_ source: Binding<Int>) -> Binding<Date> {
        Binding<Date>(
            get: {
                let calendar = DayMath.calendar
                let base = DayMath.startOfDay(.now)
                return calendar.date(byAdding: .minute, value: source.wrappedValue, to: base) ?? base
            },
            set: { newValue in
                source.wrappedValue = DayMath.minutesSinceMidnight(newValue)
            }
        )
    }
}
