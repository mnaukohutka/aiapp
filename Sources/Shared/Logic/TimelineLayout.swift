import Foundation

/// Jeden prvek dne na časové ose (hodina nebo událost).
struct TimelineSlot: Equatable, Hashable {
    var startMinute: Int
    var endMinute: Int

    var duration: Int { max(1, endMinute - startMinute) }
}

/// Rozměry časové osy. Drží se na jednom místě, aby byly konzistentní.
enum TimelineMetrics {
    static let nodeWidth: CGFloat = 52
    static let railWidth: CGFloat = 64
    static let minNodeHeight: CGFloat = 52
    static let maxNodeHeight: CGFloat = 104
    static let minGapHeight: CGFloat = 14
    static let maxGapHeight: CGFloat = 56
    /// Mezera delší než 2 h se kreslí čerchovaně a zastropuje se na 2,5 h.
    static let dashedGapMinutes: Int = 120
    static let gapCapMinutes: Int = 150
    /// Nejdelší přestávka, přes kterou se ještě spojí dvouhodinovka.
    static let maxLessonGapMinutes: Int = 30
}

/// Poměrové rozložení dne. Nejedná se o lineární přepočet minut na body.
struct TimelineLayout {
    let slots: [TimelineSlot]
    let nodeHeights: [CGFloat]
    let gapHeights: [CGFloat]
    let nodeOffsets: [CGFloat]
    let gapMinutes: [Int]
    let scale: CGFloat

    init(slots: [TimelineSlot], scale: CGFloat = 1) {
        self.slots = slots
        self.scale = max(1, scale)
        let durations = slots.map { Double($0.duration) }
        let shortest = durations.min() ?? 1
        let longest = durations.max() ?? 1

        var heights: [CGFloat] = []
        heights.reserveCapacity(slots.count)
        for duration in durations {
            // Délka vůči referenci (30 min = kruh, 120 min = plný ovál)…
            let absolute = TimelineLayout.clamp((duration - 30) / 90, 0, 1)
            // …a vůči ostatním prvkům dne.
            let relative = longest > shortest ? (duration - shortest) / (longest - shortest) : 0.35
            let factor = TimelineLayout.clamp(absolute * 0.5 + relative * 0.5, 0, 1)
            let height = TimelineMetrics.minNodeHeight
                + (TimelineMetrics.maxNodeHeight - TimelineMetrics.minNodeHeight) * CGFloat(factor)
            heights.append((height * self.scale).rounded())
        }

        var gaps: [CGFloat] = []
        var minutes: [Int] = []
        gaps.reserveCapacity(max(0, slots.count - 1))
        minutes.reserveCapacity(max(0, slots.count - 1))
        for index in 0..<max(0, slots.count - 1) {
            let raw = max(0, slots[index + 1].startMinute - slots[index].endMinute)
            let capped = min(raw, TimelineMetrics.gapCapMinutes)
            let factor = CGFloat(capped) / CGFloat(TimelineMetrics.gapCapMinutes)
            let height = TimelineMetrics.minGapHeight
                + (TimelineMetrics.maxGapHeight - TimelineMetrics.minGapHeight) * factor
            gaps.append((height * self.scale).rounded())
            minutes.append(raw)
        }

        var offsets: [CGFloat] = []
        var cursor: CGFloat = 0
        for index in heights.indices {
            offsets.append(cursor)
            cursor += heights[index]
            if index < gaps.count { cursor += gaps[index] }
        }

        self.nodeHeights = heights
        self.gapHeights = gaps
        self.nodeOffsets = offsets
        self.gapMinutes = minutes
    }

    var totalHeight: CGFloat {
        guard let last = nodeOffsets.last, let lastHeight = nodeHeights.last else { return 0 }
        return last + lastHeight
    }

    func isDashedGap(_ index: Int) -> Bool {
        guard gapMinutes.indices.contains(index) else { return false }
        return gapMinutes[index] > TimelineMetrics.dashedGapMinutes
    }

    /// Jak moc je který prvek vybarvený v daném čase (0 = šedý, 1 = plná barva).
    func progress(atMinute minute: Int) -> TimelineProgress {
        var nodeFill: [Double] = []
        nodeFill.reserveCapacity(slots.count)
        for slot in slots {
            let ratio = Double(minute - slot.startMinute) / Double(slot.duration)
            nodeFill.append(TimelineLayout.clamp(ratio, 0, 1))
        }

        var gapFill: [Double] = []
        gapFill.reserveCapacity(max(0, slots.count - 1))
        for index in 0..<max(0, slots.count - 1) {
            let gap = max(0, slots[index + 1].startMinute - slots[index].endMinute)
            guard gap > 0 else {
                gapFill.append(minute >= slots[index + 1].startMinute ? 1 : 0)
                continue
            }
            let ratio = Double(minute - slots[index].endMinute) / Double(gap)
            gapFill.append(TimelineLayout.clamp(ratio, 0, 1))
        }

        return TimelineProgress(nodeFill: nodeFill, gapFill: gapFill)
    }

    /// Svislá pozice času na ose. Používá se pro plynulé masky.
    func offset(forMinute minute: Int) -> CGFloat {
        guard let first = slots.first, let firstOffset = nodeOffsets.first else { return 0 }
        if minute <= first.startMinute { return firstOffset }

        for index in slots.indices {
            let slot = slots[index]
            let top = nodeOffsets[index]
            let height = nodeHeights[index]
            if minute <= slot.endMinute {
                let ratio = CGFloat(minute - slot.startMinute) / CGFloat(slot.duration)
                return top + height * TimelineLayout.clamp(ratio, 0, 1)
            }
            if index < gapHeights.count {
                let gapStart = slot.endMinute
                let gapEnd = slots[index + 1].startMinute
                let bottom = top + height
                if minute < gapEnd, gapEnd > gapStart {
                    let ratio = CGFloat(minute - gapStart) / CGFloat(gapEnd - gapStart)
                    return bottom + gapHeights[index] * TimelineLayout.clamp(ratio, 0, 1)
                }
            }
        }
        return totalHeight
    }

}

struct TimelineProgress: Equatable {
    var nodeFill: [Double]
    var gapFill: [Double]

    static let empty = TimelineProgress(nodeFill: [], gapFill: [])
}

private extension TimelineLayout {
    static func clamp(_ value: Double, _ lower: Double, _ upper: Double) -> Double {
        min(max(value, lower), upper)
    }

    static func clamp(_ value: CGFloat, _ lower: CGFloat, _ upper: CGFloat) -> CGFloat {
        min(max(value, lower), upper)
    }
}
