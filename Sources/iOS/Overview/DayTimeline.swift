import SwiftUI

enum DayFill: Equatable {
    case minute(Int)
    case all
    case none
}

/// Časová osa dne. Výšky prvků jsou poměrové, ne lineární přepočet minut.
struct DayTimeline: View {
    let items: [DayItem]
    let fill: DayFill
    var colors: [String: PaletteColor] = [:]
    var selectedID: String? = nil
    var onSelect: ((DayItem) -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var heightScale: CGFloat = 1

    /// Identita pro animaci. Zůstává stejná, i když se předmět přesune na jinou
    /// hodinu nebo se z něj stane dvouhodinovka, takže se prvek na ose přeskupí
    /// místo přebliknutí.
    private struct ShownItem: Identifiable, Equatable {
        let id: String
        let item: DayItem
    }

    var body: some View {
        let shown = Self.identified(LessonMerge.merged(items))
        let layout = TimelineLayout(slots: shown.map(\.item.slot), scale: heightScale)
        let fills = progress(for: layout, items: shown.map(\.item))
        let resolvedColors = colors.isEmpty
            ? Palette.contrastingColors(for: shown.map(\.item.colorName))
            : colors

        VStack(spacing: 0) {
            ForEach(Array(shown.enumerated()), id: \.element.id) { index, entry in
                let item = entry.item
                VStack(spacing: 0) {
                    TimelineRow(
                        item: item,
                        height: layout.nodeHeights[index],
                        fill: fills.nodeFill[index],
                        color: color(for: item, in: resolvedColors),
                        isSelected: item.id == selectedID,
                        action: onSelect.map { handler in { handler(item) } }
                    )
                    .frame(height: layout.nodeHeights[index])

                    if index < shown.count - 1 {
                        TimelineConnector(
                            height: layout.gapHeights[index],
                            isDashed: layout.isDashedGap(index),
                            isThin: item.isCancelled,
                            from: color(for: item, in: resolvedColors),
                            to: color(for: shown[index + 1].item, in: resolvedColors),
                            fill: fills.gapFill[index]
                        )
                        .frame(height: layout.gapHeights[index])
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topLeading)))
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: shown)
    }

    /// Barva předmětu z kontrastní palety dne.
    private func color(for item: DayItem, in colors: [String: PaletteColor]) -> Color {
        Color(palette: colors[Palette.normalized(item.colorName)] ?? Palette.color(for: item.colorName))
    }

    /// Stejný předmět (nebo událost) dostane napříč dny stejnou identitu.
    /// Pořadí výskytu rozliší předmět, který je v jednom dni vícekrát.
    private static func identified(_ items: [DayItem]) -> [ShownItem] {
        var counts: [String: Int] = [:]
        return items.map { item in
            let base: String
            switch item.kind {
            case .lesson:
                base = item.subjectID.map { "lesson-\($0.uuidString)" }
                    ?? "lesson-\(Palette.normalized(item.colorName))"
            case .event:
                base = item.sourceID.map { "event-\($0.uuidString)" }
                    ?? "event-\(Palette.normalized(item.title))"
            }
            let occurrence = counts[base, default: 0]
            counts[base] = occurrence + 1
            return ShownItem(id: "\(base)-\(occurrence)", item: item)
        }
    }

    private func progress(for layout: TimelineLayout, items: [DayItem]) -> TimelineProgress {
        switch fill {
        case .minute(let minute):
            return layout.progress(atMinute: minute)
        case .all:
            return TimelineProgress(
                nodeFill: Array(repeating: 1, count: items.count),
                gapFill: Array(repeating: 1, count: max(0, items.count - 1))
            )
        case .none:
            return TimelineProgress(
                nodeFill: Array(repeating: 0, count: items.count),
                gapFill: Array(repeating: 0, count: max(0, items.count - 1))
            )
        }
    }
}

struct TimelineRow: View {
    let item: DayItem
    let height: CGFloat
    let fill: Double
    let color: Color
    var isSelected: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 14) {
            TimelineNode(
                color: color,
                iconName: item.iconName,
                fill: fill,
                height: height,
                isCancelled: item.isCancelled,
                breakRanges: breakRanges
            )
            .frame(width: TimelineMetrics.railWidth, height: height)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(item.title)
                        .font(.headline)
                        .strikethrough(item.isCancelled)
                        .foregroundStyle(item.isCancelled ? Color.secondary : Color.primary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .contentTransition(.interpolate)
                    if item.hasExam {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Color.osaExam)
                            .accessibilityLabel("Písemka")
                    }
                    if item.hasHomework {
                        Image(systemName: "clock.fill")
                            .font(.caption)
                            .foregroundStyle(Color.osaHomework)
                            .accessibilityLabel("Domácí úkol")
                    }
                    if item.isSubstitution {
                        Image(systemName: "person.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Suplování")
                    }
                }
                if !item.subtitle.isEmpty {
                    Text(item.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .contentTransition(.interpolate)
                }
            }

            Spacer(minLength: 6)

            Text("\(DayMath.timeString(item.startMinute))–\(DayMath.timeString(item.endMinute))")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .contentTransition(.numericText())
        }
        .background(
            isSelected ? color.opacity(0.12) : Color.clear,
            in: .rect(cornerRadius: 12)
        )
        .contentShape(.rect)
        .onTapGesture { action?() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(action == nil ? AccessibilityTraits() : .isButton)
        .accessibilityHint(action == nil ? "" : "Otevře detail předmětu.")
    }

    /// Přestávky uvnitř spojeného bloku, převedené na 0...1 průběh uzlu.
    private var breakRanges: [ClosedRange<Double>] {
        let spans = item.lessonSpans
        guard spans.count > 1 else { return [] }
        let total = Double(max(1, item.endMinute - item.startMinute))
        return zip(spans, spans.dropFirst()).compactMap { pair in
            let start = Double(pair.0.endMinute - item.startMinute) / total
            let end = Double(pair.1.startMinute - item.startMinute) / total
            return end > start ? start...end : nil
        }
    }

    private var accessibilityLabel: String {
        var parts = [
            "\(DayMath.timeString(item.startMinute)) až \(DayMath.timeString(item.endMinute))",
            item.title
        ]
        if !item.subtitle.isEmpty { parts.append(item.subtitle) }
        if item.hasExam { parts.append("písemka") }
        if item.hasHomework { parts.append("domácí úkol") }
        if item.isSubstitution { parts.append("suplování") }
        if item.isCancelled { parts.append("hodina odpadá") }
        if item.lessonCount > 1 { parts.append("\(item.lessonCount) spojené hodiny") }
        return parts.joined(separator: ", ")
    }
}

/// Kolečko nebo svislý ovál s ikonou. Část pod linkou času je vybarvená.
struct TimelineNode: View {
    let color: Color
    let iconName: String
    let fill: Double
    let height: CGFloat
    let isCancelled: Bool
    /// Přestávky uvnitř dvouhodinovky, kde se tečky spojí do jedné.
    var breakRanges: [ClosedRange<Double>] = []

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var invertedColor: Color { color.readableForeground }
    private var filledHeight: CGFloat { CGFloat(max(0, min(1, fill))) * height }

    /// Vždy kapsle: kruh se tak při změně dne plynule natáhne v ovál.
    private var shape: Capsule { Capsule(style: .continuous) }

    var body: some View {
        ZStack {
            shape.fill(Color.osaFill)
            shape.fill(color)
                .mask(alignment: .top) { Rectangle().frame(height: filledHeight) }

            icon(color: .secondary, opacity: isCancelled ? 0.45 : 1)
            icon(color: invertedColor, opacity: 1)
                .mask(alignment: .top) { Rectangle().frame(height: filledHeight) }
        }
        .frame(width: TimelineMetrics.nodeWidth, height: height)
        .overlay {
            if isCancelled {
                shape.stroke(
                    Color.secondary.opacity(0.5),
                    style: StrokeStyle(lineWidth: 1.5, dash: [3, 3])
                )
            }
        }
        .overlay {
            if fill > 0.001, fill < 0.999 {
                presenceDots
            }
        }
        .animation(reduceMotion ? nil : .linear(duration: 0.5), value: fill)
        .animation(.easeInOut(duration: 0.45), value: color)
    }

    /// Dvě tečky, každá na jedné straně obvodu. Kloužou dolů s přítomností
    /// a stejně jako bod mimo hodinu jemně pulzují.
    private var presenceDots: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let radiusX = max(3, width / 2 - 7)
            let radiusY = max(3, height / 2 - 7)
            let offset = min(radiusY, max(-radiusY, filledHeight - height / 2))
            let ratio = offset / radiusY
            let halfWidth = radiusX * (1 - ratio * ratio).squareRoot()
            let y = height / 2 + offset
            // O přestávce se dvě tečky stáhnou do středu a splynou v jednu.
            let merge = mergeFactor(at: fill)
            let dotOffset = halfWidth * (1 - merge)

            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: width / 2 - dotOffset, y: y))
                    path.addLine(to: CGPoint(x: width / 2 + dotOffset, y: y))
                }
                .stroke(.white.opacity(0.8), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))

                PresenceDot(color: color)
                    .position(x: width / 2 - dotOffset, y: y)
                PresenceDot(color: color)
                    .position(x: width / 2 + dotOffset, y: y)
                    .opacity(1 - merge)
            }
            .shadow(color: color.opacity(0.85), radius: 4)
            .animation(reduceMotion ? nil : .linear(duration: 0.5), value: filledHeight)
        }
        .allowsHitTesting(false)
    }

    /// 0 mimo přestávku, 1 uprostřed přestávky.
    private func mergeFactor(at fill: Double) -> Double {
        for range in breakRanges where range.contains(fill) {
            let length = range.upperBound - range.lowerBound
            guard length > 0 else { return 1 }
            let position = (fill - range.lowerBound) / length
            return sin(.pi * position)
        }
        return 0
    }

    private func icon(color: Color, opacity: Double) -> some View {
        Image(systemName: iconName)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(color)
            .opacity(opacity)
            .contentTransition(.symbolEffect(.replace))
    }
}

struct TimelineConnector: View {
    let height: CGFloat
    let isDashed: Bool
    let isThin: Bool
    let from: Color
    let to: Color
    let fill: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 0) {
            ZStack(alignment: .top) {
                VerticalLine()
                    .stroke(Color.osaFill, style: strokeStyle)
                VerticalLine()
                    .stroke(
                        LinearGradient(colors: [from, to], startPoint: .top, endPoint: .bottom),
                        style: strokeStyle
                    )
                    .mask(alignment: .top) {
                        Rectangle().frame(height: CGFloat(max(0, min(1, fill))) * height)
                    }
            }
            .frame(width: TimelineMetrics.railWidth, height: height)
            .overlay(alignment: .top) {
                if fill > 0.03, fill < 0.97 {
                    Circle()
                        .fill(.white)
                        .frame(width: 7, height: 7)
                        .shadow(color: from.opacity(0.85), radius: 5)
                        .scaleEffect(pulse ? 1.25 : 0.85)
                        .opacity(pulse ? 1 : 0.7)
                        .offset(y: CGFloat(min(max(fill, 0), 1)) * height - 3.5)
                        .allowsHitTesting(false)
                        .onAppear {
                            guard !reduceMotion else { return }
                            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) {
                                pulse = true
                            }
                        }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var strokeStyle: StrokeStyle {
        StrokeStyle(
            lineWidth: isThin ? 1.5 : 3,
            lineCap: .round,
            dash: isDashed ? [4, 7] : []
        )
    }
}

struct VerticalLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        return path
    }
}

/// Malá tečka, která dýchá. Drží si vlastní animaci, aby nehýbala polohou.
struct PresenceDot: View {
    let color: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        Circle()
            .fill(.white)
            .frame(width: 5.5, height: 5.5)
            .scaleEffect(pulse ? 1.3 : 0.8)
            .opacity(pulse ? 1 : 0.72)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
    }
}
