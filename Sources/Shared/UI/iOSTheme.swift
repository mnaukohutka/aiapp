#if os(iOS)
import SwiftUI
import UIKit

extension Color {
    static var osaBackground: Color { Color(uiColor: .systemGroupedBackground) }
    static var osaSurface: Color { Color(uiColor: .secondarySystemGroupedBackground) }
    static var osaFill: Color { Color(uiColor: .secondarySystemFill) }
    static var osaSeparator: Color { Color(uiColor: .separator) }
}

/// Liquid Glass, když je k dispozici SDK s iOS 26, jinak systémový materiál.
struct OsaGlassModifier: ViewModifier {
    var cornerRadius: CGFloat = 22

    @ViewBuilder
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            content.background(.ultraThinMaterial, in: .rect(cornerRadius: cornerRadius, style: .continuous))
        }
        #else
        content.background(.ultraThinMaterial, in: .rect(cornerRadius: cornerRadius, style: .continuous))
        #endif
    }
}

extension View {
    func osaGlass(cornerRadius: CGFloat = 22) -> some View {
        modifier(OsaGlassModifier(cornerRadius: cornerRadius))
    }

    func osaCard(cornerRadius: CGFloat = 20) -> some View {
        background(Color.osaSurface, in: .rect(cornerRadius: cornerRadius, style: .continuous))
    }
}
#endif
