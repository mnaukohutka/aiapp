import Foundation

/// Výpočet střídavých týdnů. Drží se mimo SwiftUI, aby se dal testovat.
enum LessonCycle {
    static func occurs(anchor: Date, weeks: Int, on date: Date) -> Bool {
        let period = max(1, weeks)
        let index = DayMath.weekIndex(from: anchor, to: date)
        return index >= 0 && index % period == 0
    }

    static func overlaps(
        newAnchor: Date,
        newWeeks: Int,
        candidateAnchor: Date,
        candidateWeeks: Int
    ) -> Bool {
        let newPeriod = max(1, newWeeks)
        let candidatePeriod = max(1, candidateWeeks)
        let cycle = leastCommonMultiple(newPeriod, candidatePeriod)
        let start = max(newAnchor, candidateAnchor)
        for offset in 0..<cycle {
            guard let date = DayMath.calendar.date(byAdding: .weekOfYear, value: offset, to: start) else {
                continue
            }
            if occurs(anchor: newAnchor, weeks: newPeriod, on: date),
               occurs(anchor: candidateAnchor, weeks: candidatePeriod, on: date) {
                return true
            }
        }
        return false
    }

    private static func leastCommonMultiple(_ lhs: Int, _ rhs: Int) -> Int {
        lhs / greatestCommonDivisor(lhs, rhs) * rhs
    }

    private static func greatestCommonDivisor(_ lhs: Int, _ rhs: Int) -> Int {
        var a = abs(lhs)
        var b = abs(rhs)
        while b != 0 {
            (a, b) = (b, a % b)
        }
        return max(1, a)
    }
}
