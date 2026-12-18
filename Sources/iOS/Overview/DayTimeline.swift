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
    var onSelect: ((DayItem) -> Void)? = nil

    var body: some View {
        let layout = TimelineLayout(slots: items.map(\.slot))
        let fills = progress(for: layout)

        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                TimelineRow(
                    item: item,
                    height: layout.nodeHeights[index],
                    fill: fills.nodeFill[index],
                    action: onSelect.map { handler in { handler(item) } }
                )
                .frame(height: layout.nodeHeights[index])

                if index < items.count - 1 {
                    TimelineConnector(
                        height: layout.gapHeights[index],
                        isDashed: layout.isDashedGap(index),
                        isThin: item.isCancelled,
                        from: Color.osa(item.colorName),
                        to: Color.osa(items[index + 1].colorName),
                        fill: fills.gapFill[index]
                    )
                    .frame(height: layout.gapHeights[index])
                }
            }
        }
    }

    private func progress(for layout: TimelineLayout) -> TimelineProgress {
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
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 14) {
            TimelineNode(
                color: Color.osa(item.colorName),
                iconName: item.iconName,
                fill: fill,
                height: height,
                isCancelled: item.isCancelled
            )
            .frame(width: TimelineMetrics.railWidth, height: height)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.headline)
                    .strikethrough(item.isCancelled)
                    .foregroundStyle(item.isCancelled ? Color.secondary : Color.primary)
                    .lineLimit(1)
                if !item.subtitle.isEmpty {
                    Text(item.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 5) {
                Text("\(DayMath.timeString(item.startMinute))–\(DayMath.timeString(item.endMinute))")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)
                HStack(spacing: 6) {
                    if item.hasExam {
                        StatusIcon(systemName: "exclamationmark.circle.fill", tint: .osaExam, label: "Písemka")
                    }
                    if item.hasHomework {
                        StatusIcon(systemName: "clock.fill", tint: .osaHomework, label: "Domácí úkol")
                    }
                    if item.isSubstitution {
                        StatusIcon(systemName: "person.fill", tint: .secondary, label: "Suplování")
                    }
                }
            }
        }
        .contentShape(.rect)
        .onTapGesture { action?() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(action == nil ? AccessibilityTraits() : .isButton)
        .accessibilityHint(action == nil ? "" : "Otevře detail předmětu.")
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

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isOval: Bool { height > TimelineMetrics.ovalThreshold }
    private var invertedColor: Color { colorScheme == .dark ? .black : .white }
    private var filledHeight: CGFloat { CGFloat(max(0, min(1, fill))) * height }

    private var shape: AnyShape {
        isOval ? AnyShape(Capsule(style: .continuous)) : AnyShape(Circle())
    }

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
            if fill > 0.03, fill < 0.97 {
                nowOrbit
            }
        }
    }

    /// Dvě světelné tečky spojené strunou. Když čas stojí uvnitř hodiny,
    /// kloužou po obvodu kolečka nebo oválu.
    private var nowOrbit: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let radiusX = max(3, width / 2 - 7)
            let radiusY = max(3, height / 2 - 7)

            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { context in
                let seconds = context.date.timeIntervalSinceReferenceDate
                let angle = (seconds.truncatingRemainder(dividingBy: 14) / 14) * 2 * .pi
                let first = CGPoint(
                    x: width / 2 + radiusX * cos(angle),
                    y: height / 2 + radiusY * sin(angle)
                )
                let second = CGPoint(
                    x: width / 2 - radiusX * cos(angle),
                    y: height / 2 - radiusY * sin(angle)
                )

                ZStack {
                    Path { path in
                        path.move(to: first)
                        path.addLine(to: second)
                    }
                    .stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))

                    Circle()
                        .fill(.white)
                        .frame(width: 5.5, height: 5.5)
                        .position(first)
                    Circle()
                        .fill(.white)
                        .frame(width: 5.5, height: 5.5)
                        .position(second)
                }
                .shadow(color: color.opacity(0.85), radius: 4)
            }
        }
        .allowsHitTesting(false)
    }

    private func icon(color: Color, opacity: Double) -> some View {
        Image(systemName: iconName)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(color)
            .opacity(opacity)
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
