import SwiftUI

/// Prázdný widget musí rozlišit volný den od chybějících dat.
struct WidgetEmptyHint: View {
    var compact: Bool = true

    private var hasStorage: Bool { WidgetData.hasSharedStorage }

    private var title: String {
        hasStorage ? "Otevři Osu" : "Chybí App Group"
    }

    private var detail: String {
        hasStorage ? "Rozvrh se načte po otevření aplikace." : "Widget nemá přístup k datům."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Image(systemName: hasStorage ? "calendar.badge.plus" : "exclamationmark.triangle")
                .font(compact ? .subheadline : .title3)
                .foregroundStyle(.secondary)
            Text(title)
                .font(compact ? .subheadline.weight(.semibold) : .title3.weight(.semibold))
            Text(detail)
                .font(compact ? .caption2 : .subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
