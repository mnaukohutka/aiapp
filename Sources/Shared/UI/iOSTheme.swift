#if os(iOS)
import SwiftUI
import UIKit

extension Color {
    static var osaBackground: Color { Color(uiColor: .systemGroupedBackground) }
    static var osaSurface: Color { Color(uiColor: .secondarySystemGroupedBackground) }
    static var osaFill: Color { Color(uiColor: .secondarySystemFill) }
    static var osaSeparator: Color { Color(uiColor: .separator) }
}

struct OsaGlassShape<S: Shape>: View {
    let shape: S
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if reduceTransparency {
            shape
                .fill(Color.osaSurface)
                .allowsHitTesting(false)
        } else {
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                shape
                    .fill(Color.clear)
                    .glassEffect(.regular, in: shape)
                    .allowsHitTesting(false)
            } else {
                shape
                    .fill(.ultraThinMaterial)
                    .allowsHitTesting(false)
            }
            #else
            shape
                .fill(.ultraThinMaterial)
                .allowsHitTesting(false)
            #endif
        }
    }
}

/// Liquid Glass, když je k dispozici SDK s iOS 26, jinak systémový materiál.
struct OsaGlassModifier: ViewModifier {
    var cornerRadius: CGFloat = 22
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(Color.osaSurface, in: .rect(cornerRadius: cornerRadius, style: .continuous))
        } else {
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
}

extension View {
    func osaGlass(cornerRadius: CGFloat = 22) -> some View {
        modifier(OsaGlassModifier(cornerRadius: cornerRadius))
    }

    /// Sklo jako podklad pod tlačítky. Na rozdíl od `osaGlass` nepřijímá doteky,
    /// takže tlačítka nad ním fungují.
    func osaGlassBackground<S: Shape>(_ shape: S) -> some View {
        background {
            OsaGlassShape(shape: shape)
        }
    }

    func osaCard(cornerRadius: CGFloat = 20) -> some View {
        background(Color.osaSurface, in: .rect(cornerRadius: cornerRadius, style: .continuous))
    }
}
#endif
