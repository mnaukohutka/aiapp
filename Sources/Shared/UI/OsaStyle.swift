import Foundation
import SwiftUI
#if os(iOS)
import UIKit
#endif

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

    /// Bílý nebo černý text podle jasu podkladu. Drží čitelnost i na
    /// světlejších odstínech předmětů a akcentů.
    var readableForeground: Color {
        #if os(iOS)
        let resolved = UIColor(self).resolvedColor(with: UITraitCollection.current)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return .white
        }
        func linear(_ value: CGFloat) -> Double {
            let channel = Double(value)
            return channel <= 0.03928
                ? channel / 12.92
                : pow((channel + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(red)
            + 0.7152 * linear(green)
            + 0.0722 * linear(blue)
        return luminance > 0.55 ? .black : .white
        #else
        return .white
        #endif
    }
}

/// Barevná tečka nebo štítek používaný napříč aplikací.
struct SubjectBadge: View {
    let iconName: String
    let color: Color
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: iconName)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(color.readableForeground)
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
