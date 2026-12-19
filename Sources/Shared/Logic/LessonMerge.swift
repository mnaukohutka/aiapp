import Foundation

/// Spojování stejných hodin jdoucích po sobě.
enum LessonMerge {
    /// Dvě a více stejných hodin ve stejné místnosti se spojí v jeden blok.
    /// Mezi hodinami bývá přestávka, proto se povoluje krátká mezera.
    static func merged(_ items: [DayItem]) -> [DayItem] {
        var result: [DayItem] = []
        var lastPeriod: Int?

        for item in items {
            if let last = result.last,
               last.kind == .lesson, item.kind == .lesson,
               !last.isCancelled, !item.isCancelled,
               !last.isConflict, !item.isConflict,
               sameSubject(last, item),
               last.subtitle == item.subtitle,
               last.iconName == item.iconName,
               let previous = lastPeriod, let next = item.period,
               next == previous + 1,
               item.startMinute >= last.endMinute,
               item.startMinute - last.endMinute <= TimelineMetrics.maxLessonGapMinutes {
                var joined = last
                joined.endMinute = item.endMinute
                joined.hasExam = last.hasExam || item.hasExam
                joined.hasHomework = last.hasHomework || item.hasHomework
                joined.lessonCount = last.lessonCount + item.lessonCount
                if joined.lessonSpans.isEmpty { joined.lessonSpans = [last.slot] }
                joined.lessonSpans.append(item.slot)
                result[result.count - 1] = joined
            } else {
                result.append(item)
            }
            lastPeriod = item.period
        }

        return result
    }

    private static func sameSubject(_ lhs: DayItem, _ rhs: DayItem) -> Bool {
        if let left = lhs.subjectID, let right = rhs.subjectID, left == right {
            return true
        }
        return Palette.normalized(lhs.colorName) == Palette.normalized(rhs.colorName)
    }
}
